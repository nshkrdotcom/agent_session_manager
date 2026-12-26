defmodule ASM.Options.GrokTest do
  use ASM.TestCase

  alias ASM.{Options, Provider}
  alias ASM.Options.{ProviderNativeOptionError, UnsupportedOptionError}
  alias ASM.Schema.ProviderOptions, as: ProviderOptionsSchema

  @schema Provider.resolve!(:grok).options_schema

  test "validates Grok native options behind the provider schema" do
    assert {:ok, validated} =
             Options.validate(
               [
                 provider: :grok,
                 model: "grok-4.7",
                 reasoning_effort: :low,
                 permission_mode: :bypass,
                 mode: :ask,
                 sandbox: :enabled,
                 approve_mcps: true,
                 worktree: "phase-2",
                 worktree_base: "main",
                 skip_worktree_setup: true,
                 plugin_dirs: ["/plugins/a", "/plugins/b"],
                 headers: [{"X-Trace", "trace-1"}],
                 max_turns: 2,
                 tools: ["read_file", "grep"],
                 disallowed_tools: ["web_search"],
                 allow: ["Bash(echo*)"],
                 deny: ["Bash(rm*)"]
               ],
               @schema
             )

    assert validated[:provider] == :grok
    assert validated[:reasoning_effort] == :low
    assert validated[:permission_mode] == :bypass
    assert validated[:provider_permission_mode] == :bypass
    assert validated[:mode] == :ask
    assert validated[:sandbox] == :enabled
    assert validated[:approve_mcps] == true
    assert validated[:worktree] == "phase-2"
    assert validated[:worktree_base] == "main"
    assert validated[:skip_worktree_setup] == true
    assert validated[:plugin_dirs] == ["/plugins/a", "/plugins/b"]
    assert validated[:headers] == [{"X-Trace", "trace-1"}]
    assert validated[:max_turns] == 2
    assert validated[:tools] == ["read_file", "grep"]
    assert validated[:disallowed_tools] == ["web_search"]
    assert validated[:allow] == ["Bash(echo*)"]
    assert validated[:deny] == ["Bash(rm*)"]
    assert {:ok, ^validated} = ProviderOptionsSchema.validate(validated)
  end

  test "keeps Grok ask mode separate from permission modes" do
    assert {:ok, validated} = Options.validate([provider: :grok, mode: :ask], @schema)
    assert validated[:mode] == :ask

    assert {:error, error} =
             Options.validate([provider: :grok, permission_mode: :ask], @schema)

    assert String.contains?(error.message, "Permission mode :ask is not valid")
  end

  test "does not admit a duplicate workspace option" do
    assert {:error, error} =
             Options.validate([provider: :grok, workspace: "/tmp/grok"], @schema)

    assert String.contains?(error.message, "unknown options [:workspace]")
  end

  test "strict preflight rejects Grok native options outside native boundaries" do
    assert {:error, %ProviderNativeOptionError{} = error} =
             Options.preflight(:grok, approve_mcps: true)

    assert error.key == :approve_mcps
    assert error.provider == :grok

    assert {:error, %ProviderNativeOptionError{} = error} =
             Options.preflight(:grok, worktree: "feature")

    assert error.key == :worktree
    assert error.provider == :grok
  end

  test "strict preflight treats workspace as an unsupported common key" do
    assert {:error, %UnsupportedOptionError{} = error} =
             Options.preflight(:grok, workspace: "/tmp/grok")

    assert error.key == :workspace
    assert error.provider == :grok
  end

  test "finalize_provider_opts attaches the Grok model payload and preserves native options" do
    assert {:ok, validated} =
             Options.validate(
               [provider: :grok, model: "grok-4.7", reasoning_effort: :low, mode: :plan],
               @schema
             )

    assert {:ok, finalized} =
             Options.finalize_provider_opts(:grok, Keyword.delete(validated, :provider))

    payload = Keyword.fetch!(finalized, :model_payload)

    assert payload.provider == :grok
    assert payload.requested_model == "grok-4.7"
    assert payload.resolved_model == "grok-4.7"
    assert payload.reasoning == "low"
    assert finalized[:mode] == :plan
    refute Keyword.has_key?(finalized, :model)
    refute Keyword.has_key?(finalized, :reasoning_effort)
  end
end
