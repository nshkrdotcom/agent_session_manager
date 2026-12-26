defmodule ASM.Extensions.ProviderSDK.Grok do
  @moduledoc """
  Discovery metadata and strict derivation helpers for the optional
  Grok-native ASM extension namespace.

  Grok's SDK lane is enabled once `grok_cli_sdk` is present. Core-lane
  Grok execution remains owned by `CliSubprocessCore.ProviderProfiles.Grok`.
  """

  alias ASM.Extensions.ProviderSDK.{Derivation, Extension}
  alias ASM.ProviderRegistry

  @sdk_app :grok_cli_sdk
  @sdk_module :"Elixir.GrokCliSdk"
  @sdk_options_module :"Elixir.GrokCliSdk.Options"
  @runtime_module :"Elixir.GrokCliSdk.Runtime.CLI"
  @native_capabilities [:mcp, :plugins, :worktrees]
  @native_surface_modules [@runtime_module]
  @asm_derived_option_keys [
    :model,
    :model_payload,
    :reasoning_effort,
    :cli_command,
    :cwd,
    :execution_surface,
    :timeout_ms
  ]

  @spec extension() :: Extension.t()
  def extension do
    Extension.new!(
      id: :grok,
      provider: :grok,
      namespace: __MODULE__,
      sdk_app: @sdk_app,
      sdk_module: @sdk_module,
      description: "Optional Grok-native extension namespace above the normalized ASM kernel.",
      sdk_available?: available?(),
      native_capabilities: @native_capabilities,
      native_surface_modules: @native_surface_modules
    )
  end

  @spec available?() :: boolean()
  def available?, do: ProviderRegistry.sdk_available?(:grok)

  @spec sdk_app() :: atom()
  def sdk_app, do: @sdk_app

  @spec sdk_module() :: module()
  def sdk_module, do: @sdk_module

  @spec native_capabilities() :: [atom()]
  def native_capabilities, do: @native_capabilities

  @spec native_surface_modules() :: [module()]
  def native_surface_modules, do: @native_surface_modules

  @doc """
  Derives `GrokCliSdk.Options` from strict common ASM options.

  Grok-native controls such as `:mode`, `:sandbox`, `:approve_mcps`,
  worktree flags, plugin directories, and headers belong in `:native_overrides`.
  """
  @spec derive_options(keyword(), keyword()) :: {:ok, struct()} | {:error, term()}
  def derive_options(asm_common, opts \\ [])
      when is_list(asm_common) and is_list(opts) do
    native_overrides = Keyword.get(opts, :native_overrides, [])

    with {:ok, preflight} <- Derivation.strict_common(:grok, asm_common),
         :ok <-
           Derivation.ensure_native_override_boundary(
             native_overrides,
             @asm_derived_option_keys,
             "Grok"
           ) do
      attrs =
        preflight.common
        |> sdk_option_attrs()
        |> Keyword.merge(native_overrides)

      Derivation.build_sdk_options(@sdk_options_module, attrs, "Grok")
    end
  end

  defp sdk_option_attrs(common) when is_map(common) do
    []
    |> Derivation.maybe_put(:model, Map.get(common, :model))
    |> Derivation.maybe_put(:reasoning_effort, Map.get(common, :reasoning_effort))
    |> Derivation.maybe_put(:cli_command, Map.get(common, :cli_path))
    |> Derivation.maybe_put(:cwd, Map.get(common, :cwd))
    |> Derivation.maybe_put(:execution_surface, Map.get(common, :execution_surface))
    |> Derivation.maybe_put(:timeout_ms, Map.get(common, :transport_timeout_ms))
  end
end
