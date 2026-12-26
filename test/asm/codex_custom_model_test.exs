defmodule ASM.CodexCustomModelTest do
  @moduledoc """
  ASM callers can select a Codex model newer than the shared registry via the
  `allow_unknown_model` provider option, which threads the core
  `CliSubprocessCore.ModelRegistry` `allow_unknown` pass-through. Default
  behavior (flag absent) stays strict-reject.

  This mirrors `ASM.ClaudeCustomModelTest` - `allow_unknown_model` is a
  common provider option (see `ASM.Schema.ProviderOptions.@common_fields`
  and `ASM.Options.normalize_model_input/3`), not a Claude-specific one, so
  every ASM-supported provider gets the same behavior.
  """
  use ExUnit.Case, async: true

  alias ASM.Options
  alias ASM.Options.{Amp, Antigravity, Codex, Grok}

  describe "finalize_provider_opts/3 model resolution" do
    test "Astra defaults to low and explicit Sol remains available" do
      for opts <- [[], [model: "gpt-6.2-sol", reasoning_effort: :ultra]] do
        assert {:ok, attrs} = Options.finalize_provider_opts(:codex, opts)
        payload = Keyword.fetch!(attrs, :model_payload)
        assert payload.resolved_model == if(opts == [], do: "gpt-6.3-astra", else: "gpt-6.2-sol")
        assert payload.reasoning == if(opts == [], do: "low", else: "ultra")
        refute payload.extra["unregistered"]
      end
    end

    @tag :capture_log
    test "allow_unknown_model passes an unregistered Codex model through" do
      assert {:ok, attrs} =
               Options.finalize_provider_opts(:codex,
                 model: "gpt-5.9-not-yet-released",
                 allow_unknown_model: true
               )

      payload = Keyword.fetch!(attrs, :model_payload)
      assert payload.resolved_model == "gpt-5.9-not-yet-released"
      assert payload.extra["unregistered"] == true

      # The ASM-facing / core flags must not linger in the finalized attrs.
      refute Keyword.has_key?(attrs, :allow_unknown_model)
      refute Keyword.has_key?(attrs, :allow_unknown)
    end

    test "an unregistered Codex model is rejected by default" do
      assert {:error, %ASM.Error{}} =
               Options.finalize_provider_opts(:codex, model: "gpt-5.9-not-yet-released")
    end

    test "current GPT-5.6 Codex models resolve without compatibility aliases" do
      for model <- ~w(gpt-5.6-sol gpt-5.6-terra gpt-5.6-luna) do
        assert {:ok, attrs} =
                 Options.finalize_provider_opts(:codex,
                   model: model,
                   allow_unknown_model: true
                 )

        payload = Keyword.fetch!(attrs, :model_payload)
        assert payload.resolved_model == model
        refute Map.get(payload.extra, "unregistered")
      end

      assert {:error, %ASM.Error{}} =
               Options.finalize_provider_opts(:codex, model: "gpt-5.6")
    end

    test "GPT-6 Astra resolves with aliases and low default reasoning" do
      for model_name <- ~w(gpt-6-astra gpt-6 astra) do
        assert {:ok, attrs} =
                 Options.finalize_provider_opts(:codex,
                   model: model_name
                 )

        payload = Keyword.fetch!(attrs, :model_payload)
        assert payload.resolved_model == "gpt-6-astra"
        assert payload.reasoning == "low"
        refute Map.get(payload.extra, "unregistered")
      end
    end

    test "GPT-6 Sol and Luna resolve with medium default and low effort" do
      for model <- ~w(gpt-6-sol gpt-6-luna) do
        assert {:ok, attrs} = Options.finalize_provider_opts(:codex, model: model)
        payload = Keyword.fetch!(attrs, :model_payload)
        assert payload.resolved_model == model
        assert payload.reasoning == "medium"

        assert {:ok, low_attrs} =
                 Options.finalize_provider_opts(:codex, model: model, reasoning_effort: :low)

        assert Keyword.fetch!(low_attrs, :model_payload).reasoning == "low"
      end
    end

    @tag :capture_log
    test "retired picker models remain explicit unknown-model passthroughs" do
      assert {:ok, attrs} =
               Options.finalize_provider_opts(:codex,
                 model: "gpt-5.3-codex-spark",
                 allow_unknown_model: true
               )

      payload = Keyword.fetch!(attrs, :model_payload)
      assert payload.resolved_model == "gpt-5.3-codex-spark"
      assert payload.extra["unregistered"]
    end

    test "delegates GPT-5.6 max and ultra boundaries to the shared core" do
      assert {:ok, sol} =
               Options.finalize_provider_opts(:codex,
                 model: "gpt-5.6-sol",
                 reasoning_effort: :max
               )

      assert Keyword.fetch!(sol, :model_payload).reasoning == "max"

      assert {:ok, terra} =
               Options.finalize_provider_opts(:codex,
                 model: "gpt-5.6-terra",
                 reasoning_effort: :ultra
               )

      assert Keyword.fetch!(terra, :model_payload).reasoning == "ultra"

      assert {:error, %ASM.Error{message: message}} =
               Options.finalize_provider_opts(:codex,
                 model: "gpt-5.6-luna",
                 reasoning_effort: :ultra
               )

      assert message =~ "invalid_reasoning_effort"
    end
  end

  describe "provider options schema" do
    test "allow_unknown_model is a recognized Codex provider option" do
      assert Keyword.has_key?(Codex.schema(), :allow_unknown_model)
    end

    test "allow_unknown_model is recognized for every ASM provider schema" do
      for {provider_mod, provider} <- [
            {Codex, :codex},
            {Amp, :amp},
            {Antigravity, :antigravity},
            {Grok, :grok}
          ] do
        assert Keyword.has_key?(provider_mod.schema(), :allow_unknown_model),
               "expected #{inspect(provider)} provider schema to declare allow_unknown_model"
      end
    end

    test "Codex schema admits the current max and ultra effort atoms" do
      for effort <- [:max, :ultra] do
        assert {:ok, validated} =
                 Options.validate(
                   [provider: :codex, model: "gpt-5.6-sol", reasoning_effort: effort],
                   Codex.schema()
                 )

        assert validated[:reasoning_effort] == effort
      end
    end
  end
end
