defmodule ASM.GrokLiveTest do
  use ASM.SerialTestCase

  @moduletag :live
  @moduletag :grok

  test "live Grok query and stream run through the core lane" do
    prompt = "Reply with exactly: GROK_OK and no extra text."

    assert {:ok, query_result} =
             ASM.query(:grok, prompt,
               lane: :core,
               permission_mode: :bypass,
               transport_headless_timeout_ms: 120_000
             )

    assert String.contains?(query_result.text || "", "GROK_OK")

    session_id = "grok-live-" <> Integer.to_string(System.unique_integer([:positive]))

    assert {:ok, session} =
             ASM.start_session(
               session_id: session_id,
               provider: :grok,
               lane: :core,
               permission_mode: :bypass,
               transport_headless_timeout_ms: 120_000
             )

    try do
      events = ASM.stream(session, prompt) |> Enum.to_list()
      result = ASM.Stream.final_result(events)

      assert Enum.any?(events, &(&1.kind == :assistant_delta or &1.kind == :assistant_message))
      assert String.contains?(result.text || "", "GROK_OK")
    after
      _ = ASM.stop_session(session)
    end
  end

  test "live Grok exact continuation resumes the provider session" do
    cwd =
      Path.join(
        System.tmp_dir!(),
        "asm_grok_live_resume_#{System.unique_integer([:positive])}"
      )

    File.mkdir_p!(cwd)
    on_exit(fn -> File.rm_rf(cwd) end)

    session_id = "grok-live-resume-" <> Integer.to_string(System.unique_integer([:positive]))

    assert {:ok, session} =
             ASM.start_session(
               session_id: session_id,
               provider: :grok,
               lane: :core,
               cwd: cwd,
               permission_mode: :bypass,
               max_turns: 1,
               transport_headless_timeout_ms: 120_000
             )

    try do
      first_events =
        ASM.stream(
          session,
          "Remember the token GROK_RESUME_TOKEN. Reply with exactly: FIRST_OK"
        )
        |> Enum.to_list()

      first_result = ASM.Stream.final_result(first_events)
      assert String.contains?(first_result.text || "", "FIRST_OK")

      provider_session_id =
        Enum.find_value(first_events, fn event ->
          event.provider_session_id
        end)

      assert is_binary(provider_session_id) and provider_session_id != ""

      resume_events =
        ASM.stream(
          session,
          "What token did I ask you to remember? Reply with only that token.",
          continuation: %{strategy: :exact, provider_session_id: provider_session_id}
        )
        |> Enum.to_list()

      resume_result = ASM.Stream.final_result(resume_events)
      assert String.contains?(resume_result.text || "", "GROK_RESUME_TOKEN")
    after
      _ = ASM.stop_session(session)
    end
  end
end
