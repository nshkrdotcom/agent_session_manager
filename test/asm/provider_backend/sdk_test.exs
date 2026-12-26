defmodule ASM.ProviderBackend.SDKTest do
  use ASM.SerialTestCase

  alias ASM.{Execution, Provider}
  alias ASM.Execution.Environment
  alias ASM.ProviderBackend.SDK
  alias CliSubprocessCore.Event, as: CoreEvent
  alias CliSubprocessCore.{ExecutionSurface, Payload}

  defmodule ClaudeRuntimeStub do
    @moduledoc false

    def start_session(opts) when is_list(opts) do
      metadata = Keyword.get(opts, :metadata, %{})

      if is_pid(metadata[:test_pid]) do
        send(metadata[:test_pid], {:claude_runtime_start_opts, opts})
      end

      session =
        spawn_link(fn ->
          receive do
            :stop -> :ok
          end
        end)

      {:ok, session, %{runtime: :claude_stub}}
    end

    def send_input(_session, _input, _opts), do: :ok
    def end_input(_session), do: :ok
    def interrupt(_session), do: :ok
    def subscribe(_session, _pid, _ref), do: :ok
    def info(_session), do: %{runtime: :claude_stub}
    def capabilities, do: [:streaming]

    def close(session) when is_pid(session) do
      send(session, :stop)
      :ok
    end
  end

  defmodule CodexRuntimeStub do
    @moduledoc false

    def start_session(opts) when is_list(opts) do
      metadata = Keyword.get(opts, :metadata, %{})

      if is_pid(metadata[:test_pid]) do
        send(metadata[:test_pid], {:codex_runtime_start_opts, opts})
      end

      session =
        spawn_link(fn ->
          receive do
            :stop -> :ok
          end
        end)

      {:ok, session, %{runtime: :codex_stub}}
    end

    def send_input(_session, _input, _opts), do: :ok
    def end_input(_session), do: :ok
    def interrupt(_session), do: :ok
    def subscribe(_session, _pid, _ref), do: :ok
    def info(_session), do: %{runtime: :codex_stub}
    def capabilities, do: [:streaming]

    def close(session) when is_pid(session) do
      send(session, :stop)
      :ok
    end
  end

  defmodule CodexAppServerStub do
    @moduledoc false

    def connect(options, connect_opts) when is_list(connect_opts) do
      if pid = Keyword.get(connect_opts, :test_pid) do
        send(pid, {:codex_app_server_options, options})
        send(pid, {:codex_app_server_connect_opts, connect_opts})
      end

      conn = spawn_link(fn -> connection_loop(Keyword.get(connect_opts, :test_pid)) end)

      {:ok, conn}
    end

    def respond(conn, request_id, response) when is_pid(conn) do
      send(conn, {:dynamic_tool_response, request_id, response})
      :ok
    end

    def disconnect(conn) when is_pid(conn) do
      send(conn, :disconnect)
      :ok
    end

    defp connection_loop(test_pid) do
      receive do
        {:dynamic_tool_response, request_id, response} ->
          if is_pid(test_pid),
            do: send(test_pid, {:codex_app_server_response, request_id, response})

          connection_loop(test_pid)

        :disconnect ->
          :ok
      end
    end
  end

  defmodule CodexThreadRunnerStub do
    @moduledoc false

    def run_streamed(thread, prompt, opts) do
      send(opts[:test_pid], {:codex_app_server_run_streamed, thread, prompt, opts})
      {:ok, Keyword.get(opts, :codex_events, default_events())}
    end

    defp default_events do
      [
        %Codex.Events.TurnStarted{thread_id: "thread-app-1", turn_id: "turn-1"},
        %Codex.Events.DynamicToolCallRequested{
          id: "jsonrpc-1",
          thread_id: "thread-app-1",
          turn_id: "turn-1",
          call_id: "call-1",
          tool_name: "echo_json",
          arguments: %{"message" => "hello"}
        },
        %Codex.Events.ItemAgentMessageDelta{
          thread_id: "thread-app-1",
          turn_id: "turn-1",
          item: %{"text" => "done"}
        },
        %Codex.Events.TurnCompleted{
          thread_id: "thread-app-1",
          turn_id: "turn-1",
          status: "completed",
          final_response: %Codex.Items.AgentMessage{text: "done"}
        }
      ]
    end
  end

  defmodule AmpRuntimeStub do
    @moduledoc false

    def start_session(opts) when is_list(opts) do
      metadata = Keyword.get(opts, :metadata, %{})

      if is_pid(metadata[:test_pid]) do
        send(metadata[:test_pid], {:amp_runtime_start_opts, opts})
      end

      session =
        spawn_link(fn ->
          receive do
            :stop -> :ok
          end
        end)

      {:ok, session, %{runtime: :amp_stub}}
    end

    def send_input(_session, _input, _opts), do: :ok
    def end_input(_session), do: :ok
    def interrupt(_session), do: :ok
    def subscribe(_session, _pid, _ref), do: :ok
    def info(_session), do: %{runtime: :amp_stub}
    def capabilities, do: [:streaming]

    def close(session) when is_pid(session) do
      send(session, :stop)
      :ok
    end
  end

  defmodule AntigravityRuntimeStub do
    @moduledoc false

    def start_session(opts) when is_list(opts) do
      metadata = Keyword.get(opts, :metadata, %{})

      if is_pid(metadata[:test_pid]) do
        send(metadata[:test_pid], {:antigravity_runtime_start_opts, opts})
      end

      session =
        spawn_link(fn ->
          receive do
            :stop -> :ok
          end
        end)

      {:ok, session, %{runtime: :antigravity_stub}}
    end

    def send_input(_session, _input, _opts), do: :ok
    def end_input(_session), do: :ok
    def interrupt(_session), do: :ok
    def subscribe(_session, _pid, _ref), do: :ok
    def info(_session), do: %{runtime: :antigravity_stub}
    def capabilities, do: [:streaming]

    def close(session) when is_pid(session) do
      send(session, :stop)
      :ok
    end
  end

  defmodule GrokRuntimeStub do
    @moduledoc false

    def start_session(opts) when is_list(opts) do
      metadata = Keyword.get(opts, :metadata, %{})

      if is_pid(metadata[:test_pid]) do
        send(metadata[:test_pid], {:grok_runtime_start_opts, opts})
      end

      session =
        spawn_link(fn ->
          receive do
            :stop -> :ok
          end
        end)

      {:ok, session, %{runtime: :grok_stub}}
    end

    def send_input(_session, _input, _opts), do: :ok
    def end_input(_session), do: :ok
    def interrupt(_session), do: :ok
    def subscribe(_session, _pid, _ref), do: :ok
    def info(_session), do: %{runtime: :grok_stub}
    def capabilities, do: [:streaming, :mcp, :plugins, :worktrees]

    def close(session) when is_pid(session) do
      send(session, :stop)
      :ok
    end
  end

  test "claude sdk backend forwards stderr buffer size as a runtime option" do
    provider = %{Provider.resolve!(:claude) | sdk_runtime: ClaudeRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config:
        execution_config(
          surface_kind: :ssh_exec,
          transport_options: [destination: "claude.sdk.example", port: 2222],
          target_id: "claude-target-1",
          observability: %{suite: :sdk}
        ),
      continuation: %{strategy: :latest},
      provider_opts: [
        model: "sonnet",
        reasoning_effort: :xhigh,
        max_stderr_buffer_bytes: 2048,
        system_prompt: %{type: :preset, preset: :claude_code, append: "Stay concise."},
        append_system_prompt: "Include exact file paths."
      ],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert info.lane == :sdk
    assert info.provider == :claude

    assert_receive {:claude_runtime_start_opts, start_opts}

    assert Keyword.get(start_opts, :max_stderr_buffer_size) == 2048
    assert %ClaudeAgentSDK.Options{} = Keyword.fetch!(start_opts, :options)

    assert %CliSubprocessCore.ExecutionSurface{} =
             execution_surface = Keyword.fetch!(start_opts, :execution_surface)

    assert execution_surface.surface_kind == :ssh_exec
    assert execution_surface.transport_options[:destination] == "claude.sdk.example"
    assert execution_surface.target_id == "claude-target-1"
    assert execution_surface.observability == %{suite: :sdk}
    assert Keyword.fetch!(start_opts, :options).execution_surface == execution_surface
    assert Keyword.fetch!(start_opts, :options).continue_conversation == true
    assert Keyword.fetch!(start_opts, :options).resume == nil
    assert Keyword.fetch!(start_opts, :options).effort == :xhigh

    assert Keyword.fetch!(start_opts, :options).system_prompt == %{
             type: :preset,
             preset: :claude_code,
             append: "Stay concise."
           }

    assert Keyword.fetch!(start_opts, :options).append_system_prompt ==
             "Include exact file paths."

    metadata = Keyword.fetch!(start_opts, :metadata)
    assert metadata[:lane] == :sdk
    assert metadata[:asm_provider] == :claude
  end

  test "codex sdk backend propagates payload-derived oss settings into thread options" do
    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config:
        execution_config(
          surface_kind: :ssh_exec,
          transport_options: [destination: "codex.sdk.example"],
          lease_ref: "lease-123"
        ),
      continuation: %{strategy: :exact, provider_session_id: "codex-thread-123"},
      provider_opts: [
        model: "gpt-6-luna",
        system_prompt: "Stay inside the repo instructions.",
        reasoning_effort: :high,
        provider_backend: :model_provider,
        model_provider: "gateway"
      ],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert info.lane == :sdk
    assert info.provider == :codex

    assert_receive {:codex_runtime_start_opts, start_opts}

    assert %Codex.Exec.Options{} = exec_opts = Keyword.fetch!(start_opts, :exec_opts)
    assert %Codex.Options{} = exec_opts.codex_opts
    assert %Codex.Thread{} = exec_opts.thread
    assert %Codex.Thread.Options{} = exec_opts.thread.thread_opts

    assert %CliSubprocessCore.ExecutionSurface{} =
             execution_surface = Keyword.fetch!(start_opts, :execution_surface)

    assert execution_surface.surface_kind == :ssh_exec
    assert execution_surface.transport_options[:destination] == "codex.sdk.example"
    assert execution_surface.lease_ref == "lease-123"
    assert exec_opts.execution_surface == execution_surface
    assert exec_opts.codex_opts.execution_surface == execution_surface
    assert exec_opts.thread.thread_id == "codex-thread-123"
    assert exec_opts.thread.resume == nil
    assert exec_opts.thread.thread_opts.model_provider == "gateway"
    assert exec_opts.thread.thread_opts.oss == false
    assert exec_opts.thread.thread_opts.local_provider == nil
    assert exec_opts.thread.thread_opts.base_instructions == "Stay inside the repo instructions."

    metadata = Keyword.fetch!(start_opts, :metadata)
    assert metadata[:lane] == :sdk
    assert metadata[:asm_provider] == :codex
  end

  test "codex sdk backend applies governed materialized runtime without ambient auth" do
    saved_env = capture_codex_env()
    clear_codex_env()
    on_exit(fn -> restore_env(saved_env) end)

    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config: execution_config([]),
      provider_opts: [model: "gpt-6-luna"],
      codex_materialized_runtime: materialized_codex_runtime(),
      metadata: Map.put(governed_runtime_metadata(), :test_pid, self())
    }

    assert {:ok, proxy, info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert info.lane == :sdk
    assert info.provider == :codex

    assert_receive {:codex_runtime_start_opts, start_opts}

    assert %Codex.Exec.Options{} = exec_opts = Keyword.fetch!(start_opts, :exec_opts)
    assert exec_opts.codex_opts.codex_path_override == "/materialized/bin/codex"
    assert exec_opts.codex_opts.api_key == nil
    assert exec_opts.thread.thread_opts.working_directory == "/workspace/project"
    assert exec_opts.env == %{"CODEX_HOME" => "/materialized/codex-home"}
    assert exec_opts.clear_env? == true

    metadata = Keyword.fetch!(start_opts, :metadata)
    assert metadata[:codex_materialization].env_keys == ["CODEX_HOME"]
    assert metadata[:codex_materialization].command == :redacted_materialized_command
    refute String.contains?(inspect(metadata[:codex_materialization]), "/materialized/bin/codex")
  end

  test "codex sdk backend rejects governed provider auth option smuggling" do
    saved_env = capture_codex_env()
    clear_codex_env()
    on_exit(fn -> restore_env(saved_env) end)

    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config: execution_config([]),
      provider_opts: [model: "gpt-6-luna", env: %{"CODEX_API_KEY" => "secret"}],
      codex_materialized_runtime: materialized_codex_runtime(),
      metadata: governed_runtime_metadata()
    }

    assert {:error, error} = SDK.start_run(config)
    assert error.kind == :config_invalid
    assert String.contains?(error.message, "governed Codex strict mode rejects")
  end

  test "codex app-server backend applies governed materialized launch context" do
    saved_env = capture_codex_env()
    clear_codex_env()
    on_exit(fn -> restore_env(saved_env) end)

    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}

    config = %{
      provider: provider,
      prompt: "use app-server",
      execution_config: execution_config([]),
      provider_opts: [app_server: true, model: "gpt-6-luna"],
      backend_opts: [
        codex_app_server_module: CodexAppServerStub,
        codex_thread_runner_module: CodexThreadRunnerStub,
        connect_opts: [test_pid: self()],
        run_opts: [test_pid: self()]
      ],
      codex_materialized_runtime: materialized_codex_runtime(),
      metadata: Map.put(governed_runtime_metadata(), :test_pid, self())
    }

    assert {:ok, session, info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(session) end)

    assert info.lane == :sdk
    assert info.provider == :codex
    assert info.runtime == ASM.ProviderBackend.SDK.CodexAppServer

    assert_receive {:codex_app_server_options, codex_opts}
    assert codex_opts.codex_path_override == "/materialized/bin/codex"
    assert codex_opts.api_key == nil

    assert_receive {:codex_app_server_connect_opts, connect_opts}
    assert connect_opts[:cwd] == "/workspace/project"
    assert connect_opts[:process_env] == %{"CODEX_HOME" => "/materialized/codex-home"}
    assert connect_opts[:clear_env?] == true
    assert connect_opts[:codex_home] == "/materialized/codex-home"
    assert connect_opts[:experimental_api] == true

    assert_receive {:codex_app_server_run_streamed, thread, "use app-server", run_opts}
    assert run_opts[:test_pid] == self()
    assert thread.thread_opts.working_directory == "/workspace/project"
  end

  test "codex app-server backend binds one exact reviewed approval hook" do
    saved_env = capture_codex_env()
    clear_codex_env()
    on_exit(fn -> restore_env(saved_env) end)

    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}
    reviewed_approval = reviewed_approval()

    config = %{
      provider: provider,
      prompt: "perform the reviewed effect",
      execution_config: execution_config([], [], provider_permission_mode: :auto_edit),
      provider_opts: [
        app_server: true,
        model: "gpt-6-luna",
        reviewed_approval: reviewed_approval
      ],
      backend_opts: [
        codex_app_server_module: CodexAppServerStub,
        codex_thread_runner_module: CodexThreadRunnerStub,
        connect_opts: [test_pid: self()],
        run_opts: [test_pid: self()]
      ],
      codex_materialized_runtime: materialized_codex_runtime(),
      metadata: Map.put(governed_runtime_metadata(), :test_pid, self())
    }

    assert {:ok, session, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(session) end)

    assert_receive {:codex_app_server_run_streamed, thread, prompt, _run_opts}

    assert thread.thread_opts.approval_hook ==
             ASM.ProviderBackend.SDK.CodexReviewedApproval

    binding = thread.thread_opts.metadata["asm_reviewed_codex_approval"]
    assert binding.effect_ref == reviewed_approval.effect_ref
    assert binding.workspace_root == reviewed_approval.workspace_root
    assert binding.content_digest == reviewed_approval.content_digest
    refute Map.has_key?(binding, :reviewed_content)
    assert prompt =~ binding.inner_command
    assert prompt =~ "Execute exactly this one command"
  end

  test "codex sdk backend selects app-server runtime when host dynamic tools are requested" do
    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}
    subscription_ref = make_ref()

    host_tools = [
      %{
        name: "echo_json",
        description: "Echo JSON arguments",
        input_schema: %{
          "type" => "object",
          "properties" => %{"message" => %{"type" => "string"}},
          "required" => ["message"]
        }
      }
    ]

    config = %{
      provider: provider,
      prompt: "use echo_json",
      execution_config: execution_config([]),
      provider_opts: [
        app_server: true,
        host_tools: host_tools,
        system_prompt: "Use dynamic tools when requested."
      ],
      backend_opts: [
        codex_app_server_module: CodexAppServerStub,
        codex_thread_runner_module: CodexThreadRunnerStub,
        connect_opts: [test_pid: self()],
        run_opts: [test_pid: self()]
      ],
      tools: %{
        "echo_json" => fn args -> {:ok, %{"echo" => args}} end
      },
      subscriber_pid: self(),
      subscription_ref: subscription_ref,
      metadata: %{test_pid: self()}
    }

    assert {:ok, session, info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(session) end)

    assert info.lane == :sdk
    assert info.provider == :codex
    assert info.runtime == ASM.ProviderBackend.SDK.CodexAppServer
    assert :app_server in info.capabilities
    assert :host_tools in info.capabilities

    assert_receive {:codex_app_server_connect_opts, connect_opts}
    assert connect_opts[:experimental_api] == true

    assert_receive {:codex_app_server_run_streamed, thread, "use echo_json", run_opts}
    assert run_opts[:test_pid] == self()
    assert %Codex.Thread.Options{} = thread.thread_opts
    assert {:app_server, conn} = thread.thread_opts.transport
    assert is_pid(conn)
    assert [%{"name" => "echo_json"}] = thread.thread_opts.dynamic_tools

    assert_receive %ASM.ProviderBackend.Event{
      subscription_ref: ^subscription_ref,
      asm_event: %ASM.Event{
        kind: :host_tool_requested,
        payload: %ASM.HostTool.Request{
          id: "jsonrpc-1",
          provider_session_id: "thread-app-1",
          provider_turn_id: "turn-1",
          tool_name: "echo_json",
          arguments: %{"message" => "hello"}
        }
      }
    }

    assert_receive %ASM.ProviderBackend.Event{
      subscription_ref: ^subscription_ref,
      asm_event: %ASM.Event{
        kind: :host_tool_completed,
        payload: %ASM.HostTool.Response{request_id: "jsonrpc-1", success?: true}
      }
    }

    assert_receive %ASM.ProviderBackend.Event{
      subscription_ref: ^subscription_ref,
      core_event: %CliSubprocessCore.Event{kind: :assistant_delta}
    }

    assert_receive %ASM.ProviderBackend.Event{
      subscription_ref: ^subscription_ref,
      core_event: %CliSubprocessCore.Event{kind: :result, provider_session_id: "thread-app-1"}
    }

    refute_receive %ASM.ProviderBackend.Event{
                     subscription_ref: ^subscription_ref,
                     core_event: %CliSubprocessCore.Event{kind: :assistant_message}
                   },
                   50
  end

  test "codex app-server backend normalizes lifecycle, approval, user-input, usage, and raw events" do
    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}
    subscription_ref = make_ref()

    codex_events = [
      %Codex.Events.TurnStarted{thread_id: "thread-app-2", turn_id: "turn-2"},
      %Codex.Events.ThreadTokenUsageUpdated{
        thread_id: "thread-app-2",
        turn_id: "turn-2",
        usage: %{"input_tokens" => 10, "output_tokens" => 4},
        delta: %{"input_tokens" => 1},
        rate_limits: %{"requests" => %{"remaining" => 8}}
      },
      %Codex.Events.AccountRateLimitsUpdated{
        thread_id: "thread-app-2",
        turn_id: "turn-2",
        rate_limits: %{"requests" => %{"remaining" => 7}}
      },
      %Codex.Events.CommandApprovalRequested{
        id: "approval-jsonrpc-1",
        thread_id: "thread-app-2",
        turn_id: "turn-2",
        item_id: "item-command-1",
        approval_id: "approval-1",
        command: "mix test",
        cwd: "/workspace/project"
      },
      %Codex.Events.FileApprovalRequested{
        id: 0,
        thread_id: "thread-app-2",
        turn_id: "turn-2",
        item_id: "item-file-1"
      },
      %Codex.Events.RequestUserInput{
        id: "input-jsonrpc-1",
        thread_id: "thread-app-2",
        turn_id: "turn-2",
        item_id: "item-input-1",
        questions: [
          %{
            "id" => "choice",
            "header" => "Mode",
            "question" => "Continue?",
            "options" => [%{"label" => "Continue", "description" => "Proceed"}]
          }
        ]
      },
      %Codex.Events.Error{
        message: "diagnostic: retrying",
        thread_id: "thread-app-2",
        turn_id: "turn-2",
        codex_error_info: %{"code" => "rate-limit"},
        will_retry: true
      },
      %Codex.Events.TurnFailed{
        thread_id: "thread-app-2",
        turn_id: "turn-2",
        error: %{"message" => "tool timed out", "code" => "timeout"}
      },
      %Codex.Events.TurnAborted{turn_id: "turn-2", reason: :cancelled},
      {:bad, :codex_event},
      %Codex.Events.TurnCompleted{
        thread_id: "thread-app-2",
        turn_id: "turn-2",
        status: "completed",
        final_response: %Codex.Items.AgentMessage{text: "done"},
        usage: %{"input_tokens" => 10, "output_tokens" => 4}
      }
    ]

    config = %{
      provider: provider,
      prompt: "exercise app-server events",
      execution_config: execution_config([]),
      provider_opts: [app_server: true, model: "gpt-6-luna"],
      backend_opts: [
        codex_app_server_module: CodexAppServerStub,
        codex_thread_runner_module: CodexThreadRunnerStub,
        connect_opts: [test_pid: self()],
        run_opts: [test_pid: self(), codex_events: codex_events]
      ],
      subscriber_pid: self(),
      subscription_ref: subscription_ref,
      metadata: %{test_pid: self(), run_id: "run-events", session_id: "session-events"}
    }

    assert {:ok, session, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(session) end)

    assert_receive {:codex_app_server_run_streamed, _thread, "exercise app-server events", _opts}

    assert %CoreEvent{kind: :run_started, provider_session_id: "thread-app-2"} =
             assert_core_event(subscription_ref, :run_started)

    assert %CoreEvent{kind: :raw, payload: %Payload.Raw{stream: :codex_usage} = usage} =
             assert_core_event(subscription_ref, :raw)

    assert get_in(usage.content, ["usage", "input_tokens"]) == 10
    assert usage.metadata.usage_scope == "absolute"

    assert %CoreEvent{kind: :raw, payload: %Payload.Raw{stream: :codex_rate_limit} = rate_limits} =
             assert_core_event(subscription_ref, :raw)

    assert get_in(rate_limits.content, ["rate_limits", "requests", "remaining"]) == 7

    assert %CoreEvent{kind: :approval_requested, payload: %Payload.ApprovalRequested{} = approval} =
             assert_core_event(subscription_ref, :approval_requested)

    assert approval.approval_id == "approval-1"
    assert approval.subject == "codex.command_approval"

    assert %CoreEvent{
             kind: :approval_requested,
             payload: %Payload.ApprovalRequested{} = file_approval
           } = assert_core_event(subscription_ref, :approval_requested)

    assert file_approval.approval_id == "0"
    assert file_approval.subject == "codex.file_approval"

    assert %CoreEvent{kind: :approval_requested, payload: %Payload.ApprovalRequested{} = input} =
             assert_core_event(subscription_ref, :approval_requested)

    assert input.approval_id == "input-jsonrpc-1"
    assert input.subject == "codex.user_input"

    assert_receive {:codex_app_server_response, "input-jsonrpc-1",
                    %{"answers" => %{"choice" => %{"answers" => ["Continue"]}}}}

    assert %CoreEvent{kind: :approval_resolved, payload: %Payload.ApprovalResolved{} = resolved} =
             assert_core_event(subscription_ref, :approval_resolved)

    assert resolved.approval_id == "input-jsonrpc-1"
    assert resolved.decision == :allow
    assert resolved.reason == "auto_answered"

    assert %CoreEvent{
             kind: :error,
             payload: %Payload.Error{code: "rate_limit", severity: :warning}
           } =
             assert_core_event(subscription_ref, :error)

    assert %CoreEvent{kind: :error, payload: %Payload.Error{code: "timeout"}} =
             assert_core_event(subscription_ref, :error)

    assert %CoreEvent{kind: :error, payload: %Payload.Error{code: "user_cancelled"}} =
             assert_core_event(subscription_ref, :error)

    assert %CoreEvent{
             kind: :raw,
             payload: %Payload.Raw{metadata: %{codex_event_type: "malformed"}}
           } =
             assert_core_event(subscription_ref, :raw)

    assert %CoreEvent{kind: :result, payload: %Payload.Result{} = result} =
             assert_core_event(subscription_ref, :result)

    assert result.output.usage == %{"input_tokens" => 10, "output_tokens" => 4}
  end

  test "codex app-server backend reports denied and failed dynamic host tools without stalling" do
    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}
    subscription_ref = make_ref()

    codex_events = [
      %Codex.Events.TurnStarted{thread_id: "thread-app-3", turn_id: "turn-3"},
      %Codex.Events.DynamicToolCallRequested{
        id: "jsonrpc-denied",
        thread_id: "thread-app-3",
        turn_id: "turn-3",
        call_id: "call-denied",
        tool_name: "missing_tool",
        arguments: %{}
      },
      %Codex.Events.DynamicToolCallRequested{
        id: "jsonrpc-failed",
        thread_id: "thread-app-3",
        turn_id: "turn-3",
        call_id: "call-failed",
        tool_name: "echo_json",
        arguments: %{"message" => "fail"}
      },
      %Codex.Events.TurnCompleted{
        thread_id: "thread-app-3",
        turn_id: "turn-3",
        status: "completed",
        final_response: %Codex.Items.AgentMessage{text: "continued"}
      }
    ]

    config = %{
      provider: provider,
      prompt: "exercise dynamic host tool denials",
      execution_config: execution_config([]),
      provider_opts: [
        app_server: true,
        host_tools: [
          %{
            name: "echo_json",
            input_schema: %{"type" => "object"},
            description: "Echo JSON"
          }
        ]
      ],
      backend_opts: [
        codex_app_server_module: CodexAppServerStub,
        codex_thread_runner_module: CodexThreadRunnerStub,
        connect_opts: [test_pid: self()],
        run_opts: [test_pid: self(), codex_events: codex_events]
      ],
      tools: %{"echo_json" => fn _args -> {:error, :boom} end},
      subscriber_pid: self(),
      subscription_ref: subscription_ref,
      metadata: %{test_pid: self()}
    }

    assert {:ok, session, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(session) end)

    assert_receive {:codex_app_server_run_streamed, _thread, "exercise dynamic host tool denials",
                    _opts}

    assert_asm_event(subscription_ref, :host_tool_requested)

    assert %ASM.Event{payload: %ASM.HostTool.Response{request_id: "jsonrpc-denied"}} =
             assert_asm_event(subscription_ref, :host_tool_denied)

    assert_asm_event(subscription_ref, :host_tool_requested)

    assert %ASM.Event{payload: %ASM.HostTool.Response{request_id: "jsonrpc-failed"}} =
             assert_asm_event(subscription_ref, :host_tool_failed)

    assert %CoreEvent{kind: :result, provider_session_id: "thread-app-3"} =
             assert_core_event(subscription_ref, :result)
  end

  test "amp sdk backend maps ASM bypass mode to dangerously_allow_all and keeps safe defaults" do
    provider = %{Provider.resolve!(:amp) | sdk_runtime: AmpRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config:
        execution_config(
          surface_kind: :ssh_exec,
          transport_options: [destination: "amp.sdk.example"],
          boundary_class: :workspace
        ),
      continuation: %{strategy: :latest},
      provider_opts: [
        model: "amp-1",
        permission_mode: :bypass,
        provider_permission_mode: :dangerously_allow_all,
        transport_headless_timeout_ms: 7_654
      ],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert info.lane == :sdk
    assert info.provider == :amp

    assert_receive {:amp_runtime_start_opts, start_opts}

    assert %AmpSdk.Types.Options{} = options = Keyword.fetch!(start_opts, :options)

    assert %CliSubprocessCore.ExecutionSurface{} =
             execution_surface = Keyword.fetch!(start_opts, :execution_surface)

    assert execution_surface.surface_kind == :ssh_exec
    assert execution_surface.transport_options[:destination] == "amp.sdk.example"
    assert execution_surface.boundary_class == :workspace
    assert options.execution_surface == execution_surface
    assert options.continue_thread == true
    assert options.dangerously_allow_all == true
    assert options.no_ide == true
    assert options.no_notifications == true
    assert options.transport_headless_timeout_ms == 7_654

    metadata = Keyword.fetch!(start_opts, :metadata)
    assert metadata[:lane] == :sdk
    assert metadata[:asm_provider] == :amp
  end

  test "antigravity sdk backend threads the finite headless transport timeout" do
    provider = %{Provider.resolve!(:antigravity) | sdk_runtime: AntigravityRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config:
        execution_config(
          surface_kind: :ssh_exec,
          transport_options: [destination: "antigravity.sdk.example"],
          boundary_class: :workspace
        ),
      continuation: %{strategy: :latest},
      provider_opts: [
        model: "gemini-helium-high",
        output_schema: %{"type" => "object"},
        allow_unknown_model: true,
        transport_headless_timeout_ms: 8_765
      ],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert info.lane == :sdk
    assert info.provider == :antigravity

    assert_receive {:antigravity_runtime_start_opts, start_opts}

    assert %AntigravityCliSdk.Options{} = options = Keyword.fetch!(start_opts, :options)
    assert options.transport_headless_timeout_ms == 8_765
    assert options.continue == true
    assert options.output_schema == %{"type" => "object"}
    assert Keyword.fetch!(start_opts, :prompt) == "hello"

    metadata = Keyword.fetch!(start_opts, :metadata)
    assert metadata[:lane] == :sdk
    assert metadata[:asm_provider] == :antigravity
  end

  test "grok sdk backend maps ASM options into GrokCliSdk.Options" do
    provider = %{Provider.resolve!(:grok) | sdk_runtime: GrokRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config:
        execution_config(
          surface_kind: :ssh_exec,
          transport_options: [destination: "grok.sdk.example"],
          boundary_class: :workspace
        ),
      continuation: %{strategy: :exact, provider_session_id: "grok-session-123"},
      provider_opts: [
        model: "grok-4.7",
        reasoning_effort: :low,
        mode: :ask,
        permission_mode: :bypass,
        provider_permission_mode: :bypass,
        approve_mcps: true,
        plugin_dirs: ["plugins/grok"],
        output_schema: %{"type" => "object"},
        max_turns: 2,
        tools: ["read_file"],
        disallowed_tools: ["web_search"],
        allow: ["Bash(echo*)"],
        deny: ["Bash(rm*)"],
        api_key: "sdk-key",
        env: %{"GROK_EXTRA" => "1"}
      ],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert info.lane == :sdk
    assert info.provider == :grok

    assert_receive {:grok_runtime_start_opts, start_opts}

    assert %GrokCliSdk.Options{} = options = Keyword.fetch!(start_opts, :options)

    assert %CliSubprocessCore.ExecutionSurface{} =
             execution_surface = Keyword.fetch!(start_opts, :execution_surface)

    assert execution_surface.surface_kind == :ssh_exec
    assert execution_surface.transport_options[:destination] == "grok.sdk.example"
    assert execution_surface.boundary_class == :workspace
    assert options.execution_surface == execution_surface
    assert options.mode == :ask
    assert options.permission_mode == :bypass
    assert options.model == "grok-4.7"
    assert options.model_payload.reasoning == "low"
    assert options.approve_mcps == true
    assert options.plugin_dirs == ["plugins/grok"]
    assert options.output_schema == %{"type" => "object"}
    assert options.max_turns == 2
    assert options.tools == ["read_file"]
    assert options.disallowed_tools == ["web_search"]
    assert options.allow == ["Bash(echo*)"]
    assert options.deny == ["Bash(rm*)"]
    assert options.api_key == "sdk-key"
    assert options.env == %{"GROK_EXTRA" => "1"}
    assert options.resume == "grok-session-123"
    assert Keyword.fetch!(start_opts, :prompt) == "hello"

    metadata = Keyword.fetch!(start_opts, :metadata)
    assert metadata[:lane] == :sdk
    assert metadata[:asm_provider] == :grok
  end

  test "sdk backends reject explicit approval_posture :none before runtime start" do
    provider = %{Provider.resolve!(:claude) | sdk_runtime: ClaudeRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      provider_opts: [model: "sonnet"],
      execution_config: execution_config([], approval_posture: :none)
    }

    assert {:error, error} = SDK.start_run(config)
    assert error.kind == :config_invalid
    assert error.domain == :config
    assert String.contains?(error.message, "approval_posture")
    assert String.contains?(error.message, ":none")
  end

  test "non-codex governed sdk backends reject unmanaged ambient provider auth env" do
    for {provider_name, runtime, env_key, model} <- [
          {:claude, ClaudeRuntimeStub, "ANTHROPIC_API_KEY", "sonnet"},
          {:amp, AmpRuntimeStub, "AMP_API_KEY", "amp-1"}
        ] do
      with_env(provider_env(env_key, "ambient-secret"), fn ->
        provider = %{Provider.resolve!(provider_name) | sdk_runtime: runtime}

        config = %{
          provider: provider,
          prompt: "hello",
          provider_opts: [model: model],
          execution_config: execution_config([]),
          metadata: governed_runtime_metadata(provider_name)
        }

        assert {:error, error} = SDK.start_run(config)
        assert error.kind == :config_invalid

        assert String.contains?(
                 error.message,
                 "rejects unmanaged ambient provider auth environment"
               )

        assert error.cause.env_keys == [env_key]
      end)
    end
  end

  test "non-codex governed sdk backends reject env and command override smuggling" do
    provider = %{Provider.resolve!(:claude) | sdk_runtime: ClaudeRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      provider_opts: [
        model: "sonnet",
        env: %{"ANTHROPIC_API_KEY" => "secret"},
        cli_path: "/tmp/claude"
      ],
      execution_config: execution_config([]),
      metadata: governed_runtime_metadata(:claude)
    }

    assert {:error, error} = SDK.start_run(config)
    assert error.kind == :config_invalid
    assert String.contains?(error.message, "rejects provider auth")
    assert :env in error.cause.keys
    assert :cli_path in error.cause.keys
  end

  test "codex sdk backend materializes output_schema onto disk for --output-schema" do
    schema = %{
      "type" => "object",
      "properties" => %{"answer" => %{"type" => "string"}},
      "required" => ["answer"]
    }

    test_pid = self()

    owner =
      spawn(fn ->
        {:ok, proxy, _info} =
          SDK.start_run(%{
            provider: %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub},
            prompt: "hello",
            execution_config: execution_config([]),
            provider_opts: [model: "gpt-6-luna", output_schema: schema],
            metadata: %{test_pid: test_pid}
          })

        send(test_pid, {:owner_started, self(), proxy})

        receive do
          :stop -> :ok
        end
      end)

    assert_receive {:codex_runtime_start_opts, start_opts}, 2_000
    assert_receive {:owner_started, ^owner, _proxy}, 2_000

    exec_opts = Keyword.fetch!(start_opts, :exec_opts)

    assert exec_opts.thread.thread_opts.output_schema == schema

    path = exec_opts.output_schema_path
    assert is_binary(path)
    assert File.exists?(path)
    assert Jason.decode!(File.read!(path)) == schema

    ref = Process.monitor(owner)
    Process.exit(owner, :kill)
    assert_receive {:DOWN, ^ref, :process, ^owner, :killed}, 2_000

    assert wait_until(fn -> not File.exists?(path) end),
           "output schema file #{path} survived the run owner"
  end

  test "codex sdk backend derives a completion-only posture into thread options" do
    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config: execution_config([], [], provider_permission_mode: :yolo),
      provider_opts: [model: "gpt-6-luna", completion_only: true],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert_receive {:codex_runtime_start_opts, start_opts}, 2_000

    thread_opts = Keyword.fetch!(start_opts, :exec_opts).thread.thread_opts

    assert thread_opts.sandbox == :read_only
    assert thread_opts.ask_for_approval == :never
    assert thread_opts.ephemeral == true
    assert thread_opts.ignore_user_config == true
    assert thread_opts.ignore_rules == true
    assert thread_opts.web_search_mode == :disabled
    assert thread_opts.web_search_mode_explicit == true
    assert is_nil(thread_opts.skills_enabled)

    assert {"skills.include_instructions", false} in thread_opts.config_overrides
    assert {"skills.bundled.enabled", false} in thread_opts.config_overrides

    assert thread_opts.full_auto == false
    assert thread_opts.dangerously_bypass_approvals_and_sandbox == false
  end

  test "codex sdk backend keeps the caller's posture when completion_only is off" do
    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config: execution_config([], [], provider_permission_mode: :yolo),
      provider_opts: [model: "gpt-6-luna"],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert_receive {:codex_runtime_start_opts, start_opts}, 2_000

    thread_opts = Keyword.fetch!(start_opts, :exec_opts).thread.thread_opts

    assert thread_opts.dangerously_bypass_approvals_and_sandbox == true
    assert thread_opts.ask_for_approval == nil
  end

  test "codex sdk backend derives the sandboxed automatic posture when requested" do
    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config: execution_config([], [], provider_permission_mode: :auto_edit),
      provider_opts: [model: "gpt-6-luna"],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert_receive {:codex_runtime_start_opts, start_opts}, 2_000

    thread_opts = Keyword.fetch!(start_opts, :exec_opts).thread.thread_opts

    assert thread_opts.full_auto == true
    assert thread_opts.ask_for_approval == :never
    assert thread_opts.sandbox == :workspace_write
    assert thread_opts.dangerously_bypass_approvals_and_sandbox == false
  end

  test "claude sdk backend derives a completion-only posture into sdk options" do
    provider = %{Provider.resolve!(:claude) | sdk_runtime: ClaudeRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config: execution_config([], [], provider_permission_mode: :bypass_permissions),
      provider_opts: [model: "sonnet", completion_only: true],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert_receive {:claude_runtime_start_opts, start_opts}, 2_000

    options = Keyword.fetch!(start_opts, :options)

    assert options.tools == []
    assert options.setting_sources == []
    assert options.strict_mcp_config == true
    assert options.permission_mode == :plan
  end

  test "claude sdk backend threads output_schema into structured sdk options" do
    provider = %{Provider.resolve!(:claude) | sdk_runtime: ClaudeRuntimeStub}

    schema = %{
      "type" => "object",
      "properties" => %{"message" => %{"type" => "string"}},
      "required" => ["message"]
    }

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config: execution_config([]),
      provider_opts: [model: "opus", output_schema: schema],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert_receive {:claude_runtime_start_opts, start_opts}, 2_000

    assert Keyword.fetch!(start_opts, :options).output_format == %{
             type: :json_schema,
             schema: schema,
             output_format: :stream_json
           }
  end

  test "claude sdk backend keeps the caller's posture when completion_only is off" do
    provider = %{Provider.resolve!(:claude) | sdk_runtime: ClaudeRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config: execution_config([], [], provider_permission_mode: :bypass_permissions),
      provider_opts: [model: "sonnet"],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert_receive {:claude_runtime_start_opts, start_opts}, 2_000

    options = Keyword.fetch!(start_opts, :options)

    assert options.permission_mode == :bypass_permissions
    assert options.tools == nil
    assert options.strict_mcp_config == nil
  end

  test "codex sdk backend leaves output_schema_path nil when no schema was requested" do
    provider = %{Provider.resolve!(:codex) | sdk_runtime: CodexRuntimeStub}

    config = %{
      provider: provider,
      prompt: "hello",
      execution_config: execution_config([]),
      provider_opts: [model: "gpt-6-luna"],
      metadata: %{test_pid: self()}
    }

    assert {:ok, proxy, _info} = SDK.start_run(config)
    on_exit(fn -> SDK.close(proxy) end)

    assert_receive {:codex_runtime_start_opts, start_opts}, 2_000

    exec_opts = Keyword.fetch!(start_opts, :exec_opts)
    assert exec_opts.output_schema_path == nil
  end

  defp wait_until(fun, deadline_ms \\ 2_000) when is_function(fun, 0) do
    deadline = System.monotonic_time(:millisecond) + deadline_ms
    do_wait_until(fun, deadline)
  end

  defp do_wait_until(fun, deadline) do
    cond do
      fun.() -> true
      System.monotonic_time(:millisecond) >= deadline -> false
      true -> do_wait_until(fun, deadline)
    end
  end

  defp governed_runtime_metadata do
    "sdk-governed-runtime"
    |> ASM.RuntimeAuth.new!(:codex,
      runtime_auth_mode: :governed,
      runtime_auth_scope: :governed,
      execution_context_ref: "asm-execution-context://governed/sdk",
      connector_instance_ref: "jido-connector-instance://codex/sdk-instance",
      connector_binding_ref: "jido-connector-binding://codex/sdk-binding",
      provider_account_ref: "provider-account://codex/sdk-account",
      authority_ref: "citadel-authority://decision/sdk",
      credential_lease_ref: "jido-credential-lease://lease/sdk",
      native_auth_assertion_ref: "codex-native-auth://assertion/sdk",
      target_ref: "execution-target://codex/sdk-target",
      operation_policy_ref: "operation-policy://codex/sdk"
    )
    |> ASM.RuntimeAuth.to_metadata()
  end

  defp governed_runtime_metadata(provider) when is_atom(provider) do
    "sdk-governed-runtime-#{provider}"
    |> ASM.RuntimeAuth.new!(provider,
      runtime_auth_mode: :governed,
      runtime_auth_scope: :governed,
      execution_context_ref: "asm-execution-context://governed/sdk-#{provider}",
      connector_instance_ref: "jido-connector-instance://#{provider}/sdk-instance",
      connector_binding_ref: "jido-connector-binding://#{provider}/sdk-binding",
      provider_account_ref: "provider-account://#{provider}/sdk-account",
      authority_ref: "citadel-authority://decision/sdk-#{provider}",
      credential_lease_ref: "jido-credential-lease://lease/sdk-#{provider}",
      native_auth_assertion_ref: "native-auth://assertion/sdk-#{provider}",
      target_ref: "execution-target://#{provider}/sdk-target",
      operation_policy_ref: "operation-policy://#{provider}/sdk"
    )
    |> ASM.RuntimeAuth.to_metadata()
  end

  defp materialized_codex_runtime do
    %{
      source: :verified_materializer,
      command: "/materialized/bin/codex",
      cwd: "/workspace/project",
      config_root: "/materialized/codex-home",
      env: %{"CODEX_HOME" => "/materialized/codex-home"},
      clear_env?: true,
      target_auth_posture: :materialize_on_attach,
      native_auth_assertion: %{
        introspection_level: :auth_file_metadata,
        limits: %{secrets: :redacted, token_values: :not_read},
        redacted?: true
      }
    }
  end

  defp reviewed_approval do
    content = "NSHKR P04 governed Codex effect completed."

    %{
      effect_ref: "effect://nshkr/codex/reviewed",
      workspace_root: "/workspace/project",
      relative_path: "reviewed-codex-effect.txt",
      reviewed_content: content,
      content_digest: "sha256:" <> (:crypto.hash(:sha256, content) |> Base.encode16(case: :lower))
    }
  end

  defp capture_codex_env do
    Map.new(codex_env_keys(), &{&1, ASM.Env.get(&1)})
  end

  defp clear_codex_env do
    Enum.each(codex_env_keys(), &ASM.Env.delete/1)
  end

  defp restore_env(saved) do
    Enum.each(saved, fn
      {key, nil} -> ASM.Env.delete(key)
      {key, value} -> ASM.Env.put(key, value)
    end)
  end

  defp with_env(env, fun) when is_map(env) and is_function(fun, 0) do
    saved = Map.new(env, fn {key, _value} -> {key, ASM.Env.get(key)} end)

    try do
      Enum.each(env, fn
        {key, nil} -> ASM.Env.delete(key)
        {key, value} -> ASM.Env.put(key, value)
      end)

      fun.()
    after
      restore_env(saved)
    end
  end

  defp provider_env(key, value) do
    [
      "ANTHROPIC_API_KEY",
      "ANTHROPIC_AUTH_TOKEN",
      "ANTHROPIC_BASE_URL",
      "ASM_AMP_MODEL",
      "ASM_CLAUDE_MODEL",
      "CLAUDE_CLI_PATH",
      "CLAUDE_CODE_OAUTH_TOKEN",
      "CLAUDE_CONFIG_DIR",
      "CLAUDE_HOME",
      "CLAUDE_MODEL",
      "GOOGLE_API_KEY",
      "GOOGLE_APPLICATION_CREDENTIALS",
      "AMP_API_KEY",
      "AMP_AUTH_TOKEN",
      "AMP_BASE_URL",
      "AMP_CLI_PATH",
      "AMP_HOME",
      "AMP_MODEL"
    ]
    |> Map.new(&{&1, nil})
    |> maybe_put_env(key, value)
  end

  defp maybe_put_env(env, nil, _value), do: env
  defp maybe_put_env(env, key, value), do: Map.put(env, key, value)

  defp codex_env_keys do
    ["CODEX_API_KEY", "OPENAI_API_KEY", "CODEX_HOME", "OPENAI_BASE_URL"]
  end

  defp execution_config(surface_attrs) when is_list(surface_attrs) do
    execution_config(surface_attrs, [], [])
  end

  defp execution_config(surface_attrs, environment_attrs)
       when is_list(surface_attrs) and is_list(environment_attrs) do
    execution_config(surface_attrs, environment_attrs, [])
  end

  defp execution_config(surface_attrs, environment_attrs, attrs)
       when is_list(surface_attrs) and is_list(environment_attrs) and is_list(attrs) do
    {:ok, execution_surface} = ExecutionSurface.new(surface_attrs)
    {:ok, execution_environment} = Environment.new(environment_attrs)

    struct!(Execution.Config,
      execution_mode: Keyword.get(attrs, :execution_mode, :local),
      transport_call_timeout_ms: Keyword.get(attrs, :transport_call_timeout_ms, 5_000),
      execution_surface: execution_surface,
      execution_environment: execution_environment,
      provider_permission_mode: Keyword.get(attrs, :provider_permission_mode)
    )
  end

  defp assert_core_event(subscription_ref, kind) do
    assert_receive %ASM.ProviderBackend.Event{
      subscription_ref: ^subscription_ref,
      core_event: %CoreEvent{kind: ^kind} = event
    }

    event
  end

  defp assert_asm_event(subscription_ref, kind) do
    assert_receive %ASM.ProviderBackend.Event{
      subscription_ref: ^subscription_ref,
      asm_event: %ASM.Event{kind: ^kind} = event
    }

    event
  end
end
