defmodule ASM.Extensions.ProviderSDK.GrokTest do
  use ASM.SerialTestCase

  alias ASM.Extensions.ProviderSDK.Grok
  alias ASM.Options.{ProviderMismatchError, ProviderNativeOptionError}
  alias ASM.TestSupport.OptionalSDK

  setup do
    original = Application.get_env(:agent_session_manager, ASM.ProviderRegistry)

    Application.put_env(
      :agent_session_manager,
      ASM.ProviderRegistry,
      runtime_loader: OptionalSDK.loaded_runtime_loader([:grok])
    )

    on_exit(fn ->
      if is_nil(original) do
        Application.delete_env(:agent_session_manager, ASM.ProviderRegistry)
      else
        Application.put_env(:agent_session_manager, ASM.ProviderRegistry, original)
      end
    end)

    :ok
  end

  test "extension metadata is registered with the SDK dependency wired" do
    extension = Grok.extension()

    assert extension.id == :grok
    assert extension.provider == :grok
    assert extension.namespace == Grok
    assert extension.sdk_app == :grok_cli_sdk
    assert extension.sdk_module == GrokCliSdk
    assert extension.sdk_available?
    assert :mcp in extension.native_capabilities
    assert GrokCliSdk.Runtime.CLI in extension.native_surface_modules
  end

  test "derive_options/2 rejects Grok native settings in generic ASM input" do
    assert {:error, %ProviderNativeOptionError{} = error} =
             Grok.derive_options(cwd: "/tmp/asm-grok-extension", approve_mcps: true)

    assert error.key == :approve_mcps
    assert error.provider == :grok
  end

  test "derive_options/2 rejects redundant provider options in strict common input" do
    assert {:error, %ProviderMismatchError{} = error} =
             Grok.derive_options(provider: :grok, cwd: "/tmp/asm-grok-extension")

    assert error.reason == :redundant_provider
  end

  test "derive_options/2 rejects native overrides that redefine ASM-derived fields" do
    assert {:error, error} =
             Grok.derive_options([cwd: "/tmp/asm-grok-extension"],
               native_overrides: [cwd: "/tmp/native"]
             )

    assert error.kind == :config_invalid
    assert error.domain == :config
    assert String.contains?(error.message, "native_overrides")
    assert String.contains?(error.message, ":cwd")
  end

  test "derive_options/2 builds GrokCliSdk.Options after strict common validation succeeds" do
    assert {:ok, %GrokCliSdk.Options{} = options} =
             Grok.derive_options([cwd: "/tmp/asm-grok-extension"],
               native_overrides: [mode: :ask, approve_mcps: true]
             )

    assert options.cwd == "/tmp/asm-grok-extension"
    assert options.mode == :ask
    assert options.approve_mcps == true
  end
end
