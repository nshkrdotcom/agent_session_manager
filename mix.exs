defmodule AgentSessionManager.MixProject do
  use Mix.Project

  @app :agent_session_manager
  @version "0.19.0"
  @source_url "https://github.com/nshkrdotcom/agent_session_manager"
  @homepage_url "https://hex.pm/packages/agent_session_manager"
  @docs_url "https://hexdocs.pm/agent_session_manager"

  def project do
    [
      app: @app,
      version: @version,
      elixir: "~> 1.19",
      compilers: project_compilers(),
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: description(),
      package: package(),
      docs: docs(),
      aliases: aliases(),
      dialyzer: dialyzer(),
      name: "ASM",
      source_url: @source_url,
      homepage_url: @homepage_url
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  def application do
    [
      mod: {ASM.Application, []},
      extra_applications: [:logger]
    ]
  end

  def cli do
    [preferred_envs: ["test.live": :test]]
  end

  defp project_compilers do
    if boundary_checks_enabled?() do
      [:boundary | Mix.compilers()]
    else
      Mix.compilers()
    end
  end

  defp deps do
    [
      cli_subprocess_core_dep(),
      {:boundary, "~> 0.12.1", runtime: false},
      {:jason, "~> 1.4.5"},
      {:nimble_options, "~> 1.2.0"},
      {:zoi, "~> 0.19.0 or ~> 0.20.1"},
      {:telemetry, "~> 1.4.3"},
      {:ex_doc, "~> 0.40.5", only: :dev, runtime: false},
      {:credo, "~> 1.7.19", only: [:dev, :test], runtime: false},
      {:dialyxir, "~> 1.4.9", only: :dev, runtime: false},
      {:nimble_ownership, "~> 1.0.3", only: :test},
      {:stream_data, "~> 1.4.0", only: :test},
      {:mox, "~> 1.3.2", only: :test},
      {:supertester, "~> 0.6.0", only: :test}
    ]
  end

  defp boundary_checks_enabled? do
    Mix.env() in [:dev, :test] and is_nil(Mix.ProjectStack.peek())
  end

  defp description do
    "Lean OTP-correct multi-provider CLI session runtime (ASM)."
  end

  defp dialyzer do
    [
      plt_add_apps: [:mix, :ex_unit],
      plt_core_path: "priv/plts/core",
      plt_local_path: "priv/plts"
    ]
  end

  defp aliases do
    [
      ci: [
        "format --check-formatted",
        "compile --warnings-as-errors",
        "cmd ./scripts/atom_guard.sh",
        "cmd ./scripts/secrets_guard.sh",
        "credo --strict",
        "cmd env MIX_ENV=test mix test",
        "dialyzer"
      ],
      "test.live": ["test --include live"]
    ]
  end

  defp cli_subprocess_core_dep do
    sibling_dep(:cli_subprocess_core, "~> 0.13.0", "../cli_subprocess_core")
  end

  defp sibling_dep(app, requirement, relative_path) do
    if local_sibling?(relative_path) do
      {app, path: relative_path, override: true}
    else
      {app, requirement}
    end
  end

  defp local_sibling?(relative_path) do
    not hex_packaging_task?() and
      not Enum.member?(Path.split(__DIR__), "deps") and
      File.exists?(Path.expand(Path.join(relative_path, "mix.exs"), __DIR__))
  end

  defp hex_packaging_task? do
    Enum.any?(System.argv(), &(&1 in ["hex.build", "hex.publish"]))
  end

  defp package do
    [
      name: "agent_session_manager",
      description: description(),
      files:
        ~w(
          lib assets mix.exs README.md CHANGELOG.md LICENSE
          SECURITY.md THREAT_MODEL.md GOVERNANCE.md SECURITY_ROADMAP.md
          guides examples/README.md examples/live_antigravity_schema.exs
        ),
      licenses: ["MIT"],
      maintainers: ["nshkrdotcom"],
      links: %{
        "GitHub" => @source_url,
        "Hex" => @homepage_url,
        "HexDocs" => @docs_url,
        "Changelog" => "#{@source_url}/blob/main/CHANGELOG.md",
        "License" => "#{@source_url}/blob/main/LICENSE",
        "Security Policy" => "#{@source_url}/blob/main/SECURITY.md",
        "Security Advisories" => "#{@source_url}/security/advisories"
      }
    ]
  end

  defp docs do
    [
      main: "overview",
      logo: "assets/agent_session_manager.svg",
      assets: %{"assets" => "assets"},
      source_ref: "v#{@version}",
      source_url: @source_url,
      homepage_url: @homepage_url,
      extras: extras(),
      groups_for_extras: groups_for_extras(),
      groups_for_modules: groups_for_modules(),
      nest_modules_by_prefix: [
        ASM,
        ASM.Content,
        ASM.Control,
        ASM.Extensions,
        ASM.Message,
        ASM.Options,
        ASM.Pipeline,
        ASM.Provider,
        ASM.ProviderBackend,
        ASM.Run,
        ASM.Session,
        ASM.Store,
        ASM.Stream,
        ASM.Tool
      ]
    ]
  end

  defp extras do
    [
      "README.md": [title: "Overview", filename: "overview"],
      "SECURITY.md": [title: "Security Policy"],
      "THREAT_MODEL.md": [title: "Threat Model"],
      "GOVERNANCE.md": [title: "Governance"],
      "SECURITY_ROADMAP.md": [title: "Security Roadmap"],
      "guides/execution-plane-alignment.md": [title: "Execution Plane Alignment"],
      "guides/lane-selection.md": [title: "Lane Selection"],
      "guides/provider-backends.md": [title: "Provider Backends"],
      "guides/inference-endpoints.md": [title: "Inference Endpoints"],
      "guides/common-and-partial-provider-features.md": [
        title: "Common And Partial Provider Features"
      ],
      "guides/provider-sdk-extensions.md": [title: "Provider SDK Extensions"],
      "guides/event-model-and-result-projection.md": [title: "Event Model And Result Projection"],
      "guides/recovery-projection.md": [title: "Recovery Projection"],
      "guides/approvals-and-interrupts.md": [title: "Approvals And Interrupts"],
      "guides/live-adapters.md": [title: "Live Adapters"],
      "guides/boundary-enforcement.md": [title: "Boundary Enforcement"],
      "guides/migrating-to-0.15.md": [title: "Migrating to 0.15"],
      "examples/README.md": [title: "Examples", filename: "examples"],
      "CHANGELOG.md": [title: "Changelog"],
      LICENSE: [title: "License"]
    ]
  end

  defp groups_for_extras do
    [
      "Project Overview": ["README.md"],
      "Security & Governance": [
        "SECURITY.md",
        "THREAT_MODEL.md",
        "GOVERNANCE.md",
        "SECURITY_ROADMAP.md"
      ],
      Foundations: [
        "guides/execution-plane-alignment.md",
        "guides/lane-selection.md",
        "guides/provider-backends.md",
        "guides/inference-endpoints.md",
        "guides/common-and-partial-provider-features.md",
        "guides/provider-sdk-extensions.md"
      ],
      Runtime: [
        "guides/event-model-and-result-projection.md",
        "guides/recovery-projection.md",
        "guides/approvals-and-interrupts.md",
        "guides/live-adapters.md"
      ],
      Examples: ["examples/README.md"],
      Architecture: ["guides/boundary-enforcement.md"],
      Reference: [
        "guides/migrating-to-0.15.md",
        "CHANGELOG.md",
        "LICENSE"
      ]
    ]
  end

  defp groups_for_modules do
    [
      "Public API": [
        ASM,
        ASM.Error,
        ASM.Event,
        ASM.History,
        ASM.InferenceEndpoint,
        ASM.Permission,
        ASM.ProviderRegistry,
        ASM.Result,
        ASM.Stream
      ],
      "Inference Endpoint Contracts": [
        ASM.InferenceEndpoint,
        ASM.InferenceEndpoint.BackendManifest,
        ASM.InferenceEndpoint.Compatibility,
        ASM.InferenceEndpoint.CompatibilityResult,
        ASM.InferenceEndpoint.ConsumerManifest,
        ASM.InferenceEndpoint.EndpointDescriptor,
        ASM.InferenceEndpoint.LeaseStore,
        ASM.InferenceEndpoint.Server
      ],
      Backends: [
        ASM.ProviderBackend,
        ASM.ProviderBackend.Event,
        ASM.ProviderBackend.Info,
        ASM.ProviderBackend.Core,
        ASM.ProviderBackend.Proxy,
        ASM.ProviderBackend.SDK,
        ASM.ProviderBackend.SDK.CodexAppServer,
        ASM.ProviderBackend.SdkUnavailableError
      ],
      Providers: [
        ASM.Provider,
        ASM.Provider.ExampleSupport,
        ASM.Provider.Profile,
        ASM.ProviderFeatures,
        ASM.ProviderRegistry,
        ASM.ProviderRuntimeProfile,
        ASM.Options,
        ASM.Options.Amp,
        ASM.Options.Antigravity,
        ASM.Options.Claude,
        ASM.Options.Codex,
        ASM.Options.Grok,
        ASM.Options.PartialFeatureUnsupportedError,
        ASM.Options.ProviderMismatchError,
        ASM.Options.ProviderNativeOptionError,
        ASM.Options.Shell,
        ASM.Options.UnsupportedExecutionSurfaceError,
        ASM.Options.UnsupportedOptionError,
        ASM.Options.Warning
      ],
      Runtime: [
        ASM.Run.ApprovalCoordinator,
        ASM.Run.EventReducer,
        ASM.Run.Server,
        ASM.Run.State,
        ASM.Run.Supervisor,
        ASM.Session.Continuation,
        ASM.Session.Server,
        ASM.Session.State,
        ASM.Session.Subtree,
        ASM.Session.Supervisor,
        ASM.SessionControl,
        ASM.SessionControl.Entry
      ],
      "Streaming & Tooling": [
        ASM.HostTool,
        ASM.HostTool.Request,
        ASM.HostTool.Response,
        ASM.HostTool.Spec,
        ASM.Store,
        ASM.Store.Memory,
        ASM.Stream,
        ASM.Tool,
        ASM.Tool.Executor,
        ASM.Tool.MCP
      ],
      Pipeline: [
        ASM.Pipeline,
        ASM.Pipeline.CostTracker,
        ASM.Pipeline.Plug,
        ASM.Pipeline.PolicyGuard
      ],
      "Payload Types": [
        ASM.Content,
        ASM.Content.Text,
        ASM.Content.Thinking,
        ASM.Content.ToolResult,
        ASM.Content.ToolUse,
        ASM.Control,
        ASM.Control.ApprovalRequest,
        ASM.Control.ApprovalResolution,
        ASM.Control.CostUpdate,
        ASM.Control.GuardrailTrigger,
        ASM.Control.Raw,
        ASM.Control.RunLifecycle,
        ASM.Message,
        ASM.Message.Assistant,
        ASM.Message.Error,
        ASM.Message.Partial,
        ASM.Message.Raw,
        ASM.Message.Result,
        ASM.Message.System,
        ASM.Message.Thinking,
        ASM.Message.ToolResult,
        ASM.Message.ToolUse,
        ASM.Message.User
      ],
      "Extensions/Persistence": [
        ASM.Extensions.Persistence,
        ASM.Extensions.Persistence.Adapter,
        ASM.Extensions.Persistence.FileStore,
        ASM.Extensions.Persistence.PipelinePlug,
        ASM.Extensions.Persistence.Writer
      ],
      "Extensions/Routing": [
        ASM.Extensions.Routing,
        ASM.Extensions.Routing.HealthTracker,
        ASM.Extensions.Routing.Router,
        ASM.Extensions.Routing.Strategy,
        ASM.Extensions.Routing.Strategy.Priority,
        ASM.Extensions.Routing.Strategy.RoundRobin,
        ASM.Extensions.Routing.Strategy.Weighted
      ],
      "Extensions/Policy": [
        ASM.Extensions.Policy,
        ASM.Extensions.Policy.Enforcer,
        ASM.Extensions.Policy.Violation
      ],
      "Extensions/Rendering": [
        ASM.Extensions.Rendering,
        ASM.Extensions.Rendering.Renderer,
        ASM.Extensions.Rendering.Renderers.Compact,
        ASM.Extensions.Rendering.Renderers.Verbose,
        ASM.Extensions.Rendering.Serializer,
        ASM.Extensions.Rendering.Sink,
        ASM.Extensions.Rendering.Sinks.Callback,
        ASM.Extensions.Rendering.Sinks.File,
        ASM.Extensions.Rendering.Sinks.JSONL,
        ASM.Extensions.Rendering.Sinks.TTY
      ],
      "Extensions/Workspace": [
        ASM.Extensions.Workspace,
        ASM.Extensions.Workspace.Backend,
        ASM.Extensions.Workspace.Diff,
        ASM.Extensions.Workspace.GitBackend,
        ASM.Extensions.Workspace.HashBackend,
        ASM.Extensions.Workspace.Snapshot
      ],
      "Extensions/PubSub": [
        ASM.Extensions.PubSub,
        ASM.Extensions.PubSub.Adapter,
        ASM.Extensions.PubSub.Adapters.Local,
        ASM.Extensions.PubSub.Adapters.Phoenix,
        ASM.Extensions.PubSub.Broadcaster,
        ASM.Extensions.PubSub.Payload,
        ASM.Extensions.PubSub.PipelinePlug,
        ASM.Extensions.PubSub.Topic
      ],
      "Extensions/Provider Native": [
        ASM.Extensions.Provider,
        ASM.Extensions.ProviderSDK,
        ASM.Extensions.ProviderSDK.Amp,
        ASM.Extensions.ProviderSDK.Claude,
        ASM.Extensions.ProviderSDK.Codex,
        ASM.Extensions.ProviderSDK.Grok,
        ASM.Extensions.ProviderSDK.Derivation,
        ASM.Extensions.ProviderSDK.Dispatch,
        ASM.Extensions.ProviderSDK.Extension,
        ASM.Extensions.ProviderSDK.SessionOptions
      ]
    ]
  end
end
