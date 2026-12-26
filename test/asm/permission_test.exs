defmodule ASM.PermissionTest do
  use ASM.TestCase

  alias ASM.{Permission, ProviderFeatures}

  test "Grok bypass maps to the core always-approve argv without making ask a permission" do
    assert {:ok, %{normalized: :bypass, native: :bypass}} =
             Permission.normalize(:grok, :bypass)

    assert {:ok, %{normalized: :bypass, native: :bypass}} =
             Permission.normalize(:grok, "force")

    assert ProviderFeatures.permission_mode!(:grok, :bypass).cli_args == ["--always-approve"]

    assert ProviderFeatures.permission_mode!(:grok, :bypass).cli_excerpt ==
             "--always-approve"

    assert {:error, error} = Permission.normalize(:grok, :ask)
    assert String.contains?(error.message, "Permission mode :ask is not valid")
  end
end
