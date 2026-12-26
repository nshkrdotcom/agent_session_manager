defmodule ASM.StreamTest do
  use ASM.TestCase

  alias ASM.{Content, Event, Stream}
  alias ASM.TestSupport.FakeBackend
  alias CliSubprocessCore.Payload

  defmodule CleanupMessageBackend do
    @moduledoc false
    use GenServer

    @behaviour ASM.ProviderBackend

    alias ASM.ProviderBackend.Event, as: BackendEvent
    alias ASM.ProviderBackend.Info
    alias CliSubprocessCore.Payload

    @impl true
    def start_run(config) when is_map(config) do
      with {:ok, pid} <- GenServer.start_link(__MODULE__, config) do
        {:ok, pid,
         Info.new(
           provider: config.provider.name,
           lane: :core,
           backend: __MODULE__,
           runtime: __MODULE__,
           capabilities: []
         )}
      end
    end

    @impl true
    def send_input(_pid, _input, _opts \\ []), do: :ok

    @impl true
    def end_input(_pid), do: :ok

    @impl true
    def interrupt(_pid), do: :ok

    @impl true
    def close(pid) when is_pid(pid) do
      GenServer.call(pid, :close)
    catch
      :exit, _reason -> :ok
    end

    @impl true
    def subscribe(pid, subscriber, ref)
        when is_pid(pid) and is_pid(subscriber) and is_reference(ref) do
      GenServer.call(pid, {:subscribe, subscriber, ref})
    end

    @impl true
    def info(_pid), do: Info.new(provider: :claude, lane: :core, backend: __MODULE__)

    @impl true
    def init(config), do: {:ok, %{config: config, subscriber: nil, ref: nil}}

    @impl true
    def handle_call({:subscribe, subscriber, ref}, _from, state) do
      state = %{state | subscriber: subscriber, ref: ref}
      send_event(state, :run_started, Payload.RunStarted.new(command: "cleanup-probe"))
      send_event(state, :assistant_delta, Payload.AssistantDelta.new(content: "cleanup"))
      send_event(state, :result, Payload.Result.new(status: :completed, stop_reason: :end_turn))
      {:reply, :ok, state}
    end

    def handle_call(:close, _from, state) do
      if test_pid = Keyword.get(state.config.backend_opts, :test_pid) do
        send(test_pid, {:cleanup_message_backend_closed, self()})
      end

      {:stop, :normal, :ok, state}
    end

    defp send_event(%{subscriber: subscriber, ref: ref, config: config}, kind, payload) do
      event =
        CliSubprocessCore.Event.new(kind,
          provider: config.provider.name,
          payload: payload
        )

      send(subscriber, BackendEvent.new(ref, event))
    end
  end

  defmodule HangingCloseBackend do
    @moduledoc false
    use GenServer

    @behaviour ASM.ProviderBackend

    alias ASM.ProviderBackend.{Event, Info}
    alias CliSubprocessCore.Payload

    @impl true
    def start_run(config) do
      {:ok, pid} = GenServer.start_link(__MODULE__, config)

      {:ok, pid,
       Info.new(
         provider: config.provider.name,
         lane: :core,
         backend: __MODULE__,
         runtime: __MODULE__
       )}
    end

    @impl true
    def send_input(_pid, _input, _opts \\ []), do: :ok

    @impl true
    def end_input(_pid), do: :ok

    @impl true
    def interrupt(_pid), do: :ok

    @impl true
    def close(pid), do: GenServer.call(pid, :close, :infinity)

    @impl true
    def subscribe(pid, subscriber, ref), do: GenServer.call(pid, {:subscribe, subscriber, ref})

    @impl true
    def info(_pid), do: Info.new(provider: :claude, lane: :core, backend: __MODULE__)

    @impl true
    def init(config) do
      if test_pid = Keyword.get(config.backend_opts, :test_pid) do
        send(test_pid, {:hanging_close_backend_started, self()})
      end

      {:ok, %{subscriber: nil, ref: nil}}
    end

    @impl true
    def handle_call({:subscribe, subscriber, ref}, _from, state) do
      event =
        CliSubprocessCore.Event.new(:result,
          provider: :claude,
          payload: Payload.Result.new(status: :completed, stop_reason: :end_turn)
        )

      send(subscriber, Event.new(ref, event))
      {:reply, :ok, %{state | subscriber: subscriber, ref: ref}}
    end

    def handle_call(:close, _from, state), do: {:noreply, state}
  end

  defmodule ContinuationRunProbe do
    @moduledoc false
    use GenServer

    def start_link(opts) do
      GenServer.start_link(__MODULE__, opts)
    end

    @impl true
    def init(opts) do
      test_pid = Keyword.fetch!(opts, :test_pid)
      run_id = Keyword.fetch!(opts, :run_id)
      session_id = Keyword.fetch!(opts, :session_id)
      subscriber = Keyword.fetch!(opts, :subscriber)

      send(test_pid, {:run_started, run_id, self()})
      send(test_pid, {:run_boot_opts, run_id, Keyword.take(opts, [:continuation])})

      send(
        subscriber,
        {:asm_run_event, run_id,
         Event.new(
           :run_started,
           Payload.RunStarted.new(command: "probe"),
           run_id: run_id,
           session_id: session_id,
           provider: :claude
         )}
      )

      {:ok, %{test_pid: test_pid, run_id: run_id}}
    end

    @impl true
    def handle_cast(:interrupt, state) do
      {:stop, :normal, state}
    end
  end

  test "create/3 emits backend-backed run events and final_result/1 projects text" do
    session_id = "stream-" <> Integer.to_string(System.unique_integer([:positive]))
    assert {:ok, session} = ASM.start_session(session_id: session_id, provider: :claude)

    events =
      ASM.stream(session, "hello", backend_module: FakeBackend)
      |> Enum.to_list()

    assert Enum.any?(events, &(&1.kind == :run_started))
    assert Enum.any?(events, &(&1.kind == :assistant_delta))
    assert Enum.any?(events, &(&1.kind == :result))

    result = Stream.final_result(events)
    assert result.session_id == session_id
    assert result.text == "hello"

    assert :ok = ASM.stop_session(session)
  end

  test "dedicated attempts are isolated across runs and never infer evidence from synthetic events" do
    {:ok, session} = ASM.start_session(provider: :grok, lane: :core)
    {:ok, _, first} = ASM.stream_attempt(session, "unused")
    {:ok, :accepted} = ASM.cancel_attempt(first)

    {:ok, stream, second} =
      ASM.stream_attempt(session, "test", backend_module: FakeBackend, model: "grok-4.7")

    refute first.attempt_id == second.attempt_id
    assert Stream.final_result(stream).text == "grok-4.7"

    assert {:ok, %{decision: :completed, cleanup: %{status: :partial}}} =
             ASM.await_attempt(second, 1000)

    assert {:ok, %{decision: :cancelled}} = ASM.await_attempt(first, 1000)
    ASM.stop_session(session)
  end

  test "create/3 runs Grok through the core backend option path" do
    session_id = "stream-grok-" <> Integer.to_string(System.unique_integer([:positive]))

    assert {:ok, session} =
             ASM.start_session(
               session_id: session_id,
               provider: :grok,
               lane: :core,
               permission_mode: :bypass,
               mode: :ask,
               approve_mcps: true
             )

    events =
      ASM.stream(session, "grok core",
        backend_module: FakeBackend,
        model: "grok-4.7"
      )
      |> Enum.to_list()

    assert Enum.any?(events, &(&1.provider == :grok))
    result = Stream.final_result(events)
    assert result.session_id == session_id
    assert result.text == "grok-4.7"

    assert :ok = ASM.stop_session(session)
  end

  test "final_result/1 does not duplicate Grok final assistant snapshots" do
    events = [
      Event.new(
        :assistant_delta,
        Payload.AssistantDelta.new(content: "GROK", metadata: %{source: :grok_partial}),
        run_id: "run-grok-snapshot",
        session_id: "session-grok-snapshot",
        provider: :grok
      ),
      Event.new(
        :assistant_delta,
        Payload.AssistantDelta.new(content: "_OK", metadata: %{source: :grok_partial}),
        run_id: "run-grok-snapshot",
        session_id: "session-grok-snapshot",
        provider: :grok
      ),
      Event.new(
        :assistant_message,
        Payload.AssistantMessage.new(
          content: [%{"type" => "text", "text" => "GROK_OK"}],
          metadata: %{source: :grok_final_snapshot}
        ),
        run_id: "run-grok-snapshot",
        session_id: "session-grok-snapshot",
        provider: :grok
      ),
      Event.new(
        :result,
        Payload.Result.new(status: :completed, stop_reason: :end_turn),
        run_id: "run-grok-snapshot",
        session_id: "session-grok-snapshot",
        provider: :grok
      )
    ]

    result = Stream.final_result(events)

    assert result.text == "GROK_OK"
    assert Enum.count(result.messages, &match?(%ASM.Message.Assistant{}, &1)) == 1
  end

  test "create/3 preserves non-stream mailbox messages emitted before run done" do
    session_id = "stream-cleanup-" <> Integer.to_string(System.unique_integer([:positive]))
    assert {:ok, session} = ASM.start_session(session_id: session_id, provider: :claude)

    events =
      ASM.stream(session, "hello",
        backend_module: CleanupMessageBackend,
        backend_opts: [test_pid: self()]
      )
      |> Enum.to_list()

    assert Stream.final_result(events).text == "cleanup"
    assert_receive {:cleanup_message_backend_closed, _pid}

    assert :ok = ASM.stop_session(session)
  end

  test "a backend close that hangs cannot hide terminal completion" do
    previous = Application.get_env(:agent_session_manager, :backend_close_timeout_ms)
    Application.put_env(:agent_session_manager, :backend_close_timeout_ms, 40)

    on_exit(fn ->
      if previous,
        do: Application.put_env(:agent_session_manager, :backend_close_timeout_ms, previous),
        else: Application.delete_env(:agent_session_manager, :backend_close_timeout_ms)
    end)

    session_id = "stream-hanging-close-" <> Integer.to_string(System.unique_integer([:positive]))
    assert {:ok, session} = ASM.start_session(session_id: session_id, provider: :claude)

    started_at = System.monotonic_time(:millisecond)

    events =
      ASM.stream(session, "hello",
        backend_module: HangingCloseBackend,
        backend_opts: [test_pid: self()]
      )
      |> Enum.to_list()

    assert_receive {:hanging_close_backend_started, backend_pid}
    assert Enum.any?(events, &(&1.kind == :result))
    assert System.monotonic_time(:millisecond) - started_at < 1_000

    backend_ref = Process.monitor(backend_pid)
    assert_receive {:DOWN, ^backend_ref, :process, ^backend_pid, _reason}, 1_000
    assert :ok = ASM.stop_session(session)
  end

  test "invalid execution_mode fails with config error" do
    session_id = "stream-invalid-mode-" <> Integer.to_string(System.unique_integer([:positive]))
    assert {:ok, session} = ASM.start_session(session_id: session_id, provider: :claude)

    assert {:error, error} = ASM.query(session, "hello", execution_mode: :invalid)
    assert error.kind == :config_invalid
    assert String.contains?(error.message, "execution_mode")

    assert :ok = ASM.stop_session(session)
  end

  test "removed manual remote-node execution is rejected at the public API boundary" do
    session_id = "stream-remote-mode-" <> Integer.to_string(System.unique_integer([:positive]))
    assert {:ok, session} = ASM.start_session(session_id: session_id, provider: :claude)

    assert {:error, error} =
             ASM.query(session, "hello",
               execution_mode: :remote_node,
               backend_module: FakeBackend
             )

    assert error.kind == :config_invalid
    assert String.contains?(error.message, "expected one of [:local, :runtime]")

    assert {:error, error} =
             ASM.query(session, "hello",
               driver_opts: [target: :somewhere],
               backend_module: FakeBackend
             )

    assert error.kind == :config_invalid
    assert String.contains?(error.message, "driver_opts")
    assert :ok = ASM.stop_session(session)
  end

  test "continuation is passed through ASM.stream/3 as a run option" do
    session_id = "stream-continuation-" <> Integer.to_string(System.unique_integer([:positive]))
    assert {:ok, session} = ASM.start_session(session_id: session_id, provider: :claude)

    on_exit(fn -> :ok = ASM.stop_session(session) end)

    run_id = "stream-continuation-run"

    stream =
      ASM.stream(session, "continue",
        run_id: run_id,
        run_module: ContinuationRunProbe,
        run_module_opts: [test_pid: self()],
        continuation: %{strategy: :exact, provider_session_id: "claude-session-42"}
      )

    assert [%ASM.Event{kind: :run_started, run_id: ^run_id}] = Enum.take(stream, 1)
    assert_receive {:run_boot_opts, ^run_id, boot_opts}

    assert boot_opts[:continuation] == %{
             strategy: :exact,
             provider_session_id: "claude-session-42"
           }
  end

  test "text helpers expose deltas and composed content" do
    events = [
      Event.new(
        :assistant_delta,
        Payload.AssistantDelta.new(content: "a"),
        run_id: "run-helpers",
        session_id: "session-helpers"
      ),
      Event.new(
        :assistant_message,
        Payload.AssistantMessage.new(content: [%{"type" => "text", "text" => "bc"}]),
        run_id: "run-helpers",
        session_id: "session-helpers"
      ),
      Event.new(
        :assistant_delta,
        Payload.AssistantDelta.new(content: "d"),
        run_id: "run-helpers",
        session_id: "session-helpers"
      )
    ]

    assert Stream.text_deltas(events) |> Enum.to_list() == ["a", "d"]
    assert Stream.text_content(events) |> Enum.to_list() == ["a", "bc", "d"]
    assert Stream.final_text(events) == "abcd"

    legacy =
      %ASM.Message.Assistant{content: [%Content.Text{text: "legacy"}]}
      |> then(fn payload -> [payload] end)

    assert Stream.text_content(legacy) |> Enum.to_list() == ["legacy"]
  end

  test "final_result/1 raises on empty event enumerable" do
    assert_raise ArgumentError, "stream produced no events", fn ->
      Stream.final_result([])
    end
  end
end
