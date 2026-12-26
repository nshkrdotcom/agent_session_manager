defmodule ASM do
  @moduledoc """
  Public facade for the ASM session runtime.
  """

  use Boundary,
    deps: [],
    exports: [
      Content,
      {Content, []},
      Control,
      AdapterSelectionPolicy,
      {Control, []},
      Error,
      Event,
      History,
      HostTool,
      {HostTool, []},
      InferenceEndpoint,
      ManagedSession,
      ManagedSession.Lifecycle,
      Message,
      {Message, []},
      Options,
      Pipeline.Plug,
      Permission,
      Provider,
      ProviderBackend,
      ProviderRegistry,
      Result,
      RuntimeAuth,
      RuntimeAuth.CodexMaterialization,
      SessionControl,
      Store,
      {Store, []},
      Stream,
      Telemetry
    ]

  alias ASM.{Error, Options, Result, RuntimeAuth, Session, SessionControl, Stream}

  @type session_ref :: GenServer.server()
  @type session_info :: %{
          session_id: String.t(),
          provider: ASM.Provider.provider_name(),
          options: keyword(),
          status: atom(),
          execution_context_ref: String.t(),
          connector_instance_ref: String.t(),
          runtime_auth: map()
        }

  @spec start_link(keyword()) :: {:ok, session_ref()} | {:error, Error.t() | term()}
  def start_link(opts \\ []), do: start_session(opts)

  @spec start_session(keyword()) :: {:ok, session_ref()} | {:error, Error.t() | term()}
  def start_session(opts \\ []) do
    session_id = Keyword.get_lazy(opts, :session_id, &ASM.Event.generate_id/0)
    opts = Keyword.put(opts, :session_id, session_id)

    case Session.Supervisor.start_session(opts) do
      {:ok, _subtree_pid} -> lookup_session_server(session_id)
      {:error, reason} -> {:error, reason}
    end
  end

  @spec stop_session(String.t() | pid()) :: :ok | {:error, :not_found}
  def stop_session(session_ref)

  def stop_session(session_ref) when is_binary(session_ref) do
    Session.Supervisor.stop_session(session_ref)
  end

  def stop_session(session_ref) when is_pid(session_ref) do
    case session_id(session_ref) do
      nil -> Session.Supervisor.stop_session(session_ref)
      session_id -> Session.Supervisor.stop_session(session_id)
    end
  end

  @doc """
  Open a single-use stream for a dedicated local CLI run.
  Await the returned handle separately to observe transport closure.
  """
  def stream_attempt(session, prompt, opts \\ [], control \\ []) when is_binary(prompt) do
    with {:ok, h} <- CliSubprocessCore.Attempt.open(control) do
      opts = Keyword.update(opts, :run_module_opts, [attempt: h], &Keyword.put(&1, :attempt, h))
      {:ok, stream(session, prompt, opts), h}
    end
  end

  @doc "Project a dedicated event stream into the same result as query/3."
  defdelegate attempt_result(events), to: Stream, as: :final_result

  defdelegate await_attempt(handle, timeout \\ 5000), to: CliSubprocessCore.Attempt, as: :await

  defdelegate cancel_attempt(handle, reason \\ :user_requested, timeout \\ 5000),
    to: CliSubprocessCore.Attempt,
    as: :cancel

  @spec stream(session_ref(), String.t(), keyword()) :: Enumerable.t()
  def stream(session, prompt, opts \\ []) when is_binary(prompt) do
    Stream.create(session, prompt, opts)
  end

  @spec query(session_ref() | atom(), String.t(), keyword()) ::
          {:ok, Result.t()} | {:error, Error.t()}
  def query(session_or_provider, prompt, opts \\ [])

  def query(session, prompt, opts) when is_pid(session) and is_binary(prompt) do
    result =
      session
      |> stream(prompt, opts)
      |> Stream.final_result()

    case result.error do
      nil ->
        {:ok, result}

      %Error{} = error ->
        {:error, error}
    end
  rescue
    error in [Error] ->
      {:error, error}

    error ->
      {:error, Error.new(:runtime, :runtime, Exception.message(error), cause: error)}
  end

  def query(provider, prompt, opts) when is_atom(provider) and is_binary(prompt) do
    case Options.ensure_positional_provider(provider, opts) do
      :ok ->
        query_with_provider(provider, prompt, opts)

      {:error, error} ->
        {:error,
         Error.new(:config_invalid, :config, Exception.message(error),
           cause: error,
           provider: provider
         )}
    end
  end

  # The provider form owns the session it starts. The `after` block below is
  # the ordinary teardown, but it does not run when the caller is killed
  # untrappably, so the session is additionally scoped to the caller: when the
  # caller goes down the guard terminates the subtree and its process group.
  defp query_with_provider(provider, prompt, opts) do
    session_opts =
      opts
      |> Keyword.put(:provider, provider)
      |> Keyword.put_new(:owner, self())

    case start_session(session_opts) do
      {:ok, session} ->
        run_opts = Keyword.drop(opts, [:session_id, :provider, :name, :options, :owner])

        result =
          try do
            query(session, prompt, run_opts)
          after
            _ = stop_session(session)
          end

        case result do
          {:ok, %Result{} = value} ->
            {:ok, value}

          {:error, %Error{} = error} ->
            {:error, error}
        end

      {:error, %Error{} = error} ->
        {:error, error}

      {:error, other} ->
        {:error, Error.new(:runtime, :runtime, inspect(other), cause: other)}
    end
  end

  @spec session_id(session_ref()) :: String.t() | nil
  def session_id(session) do
    Session.Server.get_state(session).session_id
  rescue
    _ -> nil
  catch
    # An owner-scoped session may already be gone by the time a caller asks,
    # and a `GenServer.call` to a dead session exits rather than raising.
    :exit, _reason -> nil
  end

  @spec session_info(session_ref()) :: {:ok, session_info()} | {:error, Error.t()}
  def session_info(session) do
    state = Session.Server.get_state(session)

    {:ok,
     %{
       session_id: state.session_id,
       provider: state.provider.name,
       options: public_session_options(state),
       status: state.status,
       execution_context_ref: state.runtime_auth.execution_context.ref,
       connector_instance_ref: state.runtime_auth.connector_instance.ref,
       runtime_auth: RuntimeAuth.to_map(state.runtime_auth)
     }}
  rescue
    error ->
      {:error, Error.new(:runtime, :runtime, "unable to read ASM session info", cause: error)}
  end

  @spec health(session_ref()) :: :healthy | :degraded | {:unhealthy, term()}
  def health(session) when is_pid(session) do
    if Process.alive?(session), do: :healthy, else: {:unhealthy, :not_alive}
  end

  def health(session_id) when is_binary(session_id) do
    case Registry.lookup(:asm_sessions, {session_id, :server}) do
      [{pid, _}] when is_pid(pid) -> health(pid)
      [] -> {:unhealthy, :not_found}
    end
  end

  @spec cost(session_ref()) :: map()
  def cost(session) do
    Session.Server.get_state(session).cost
  end

  @spec interrupt(session_ref(), String.t()) :: :ok | {:error, Error.t()}
  def interrupt(session, run_id), do: Session.Server.cancel_run(session, run_id)

  @doc """
  Hands more input to a run that is still going, without ending its turn.

  The resolved lane must explicitly declare `:incremental_input`. An open stdin
  descriptor is not enough: a CLI may leave it open without reading it after
  startup. Unsupported lanes fail closed; use `intervene/4` to interrupt and
  resume the same provider thread.
  """
  @spec send_input(session_ref(), String.t(), iodata()) :: :ok | {:error, Error.t()}
  def send_input(session, run_id, input),
    do: Session.Server.send_input(session, run_id, input)

  @spec pause(session_ref(), String.t()) :: :ok | {:error, Error.t()}
  def pause(session, run_id), do: SessionControl.pause(session, run_id)

  @spec checkpoint(session_ref()) :: {:ok, map() | nil} | {:error, Error.t()}
  def checkpoint(session), do: SessionControl.checkpoint(session)

  @spec resume_run(session_ref(), String.t(), keyword()) ::
          {:ok, String.t(), pid() | :queued} | {:error, Error.t()}
  def resume_run(session, prompt, opts \\ []),
    do: SessionControl.resume_run(session, prompt, opts)

  @spec intervene(session_ref(), String.t(), String.t(), keyword()) ::
          {:ok, String.t(), pid() | :queued} | {:error, Error.t()}
  def intervene(session, run_id, prompt, opts \\ []),
    do: SessionControl.intervene(session, run_id, prompt, opts)

  @spec list_provider_sessions(session_ref() | atom(), keyword()) ::
          {:ok, [SessionControl.Entry.t()]} | {:error, Error.t()}
  def list_provider_sessions(provider_or_session, opts \\ []),
    do: SessionControl.list_provider_sessions(provider_or_session, opts)

  @doc "Revokes a governed managed session by opaque session id."
  @spec revoke_managed_session(String.t(), map() | keyword()) ::
          :ok | {:error, Error.t() | :not_found}
  def revoke_managed_session(session_id, revocation) when is_binary(session_id),
    do: Session.Supervisor.revoke_managed_session(session_id, revocation)

  @doc "Closes a governed managed session materialization by opaque session id."
  @spec cleanup_managed_session(String.t(), atom()) ::
          :ok | {:error, Error.t() | :not_found}
  def cleanup_managed_session(session_id, reason \\ :scope_closed)
      when is_binary(session_id) and is_atom(reason),
      do: Session.Supervisor.cleanup_managed_session(session_id, reason)

  @spec approve(session_ref(), String.t(), :allow | :deny) :: :ok | {:error, Error.t()}
  def approve(session, approval_id, decision),
    do: Session.Server.resolve_approval(session, approval_id, decision)

  defp public_session_options(%{
         runtime_auth: %RuntimeAuth{managed_binding: nil},
         options: options
       }),
       do: options

  defp public_session_options(%{runtime_auth: %RuntimeAuth{}, options: options}) do
    Keyword.drop(options, [
      :codex_materialized_runtime,
      :materialized_runtime,
      :managed_session,
      :managed_binding,
      :materialization_request,
      :secret_material,
      :workspace_root,
      :reviewed_approval,
      :execution_environment,
      :execution_surface
    ])
  end

  defp lookup_session_server(session_id) do
    case Registry.lookup(:asm_sessions, {session_id, :server}) do
      [{pid, _}] ->
        {:ok, pid}

      [] ->
        {:error, Error.new(:runtime, :runtime, "Session server not found")}
    end
  end
end
