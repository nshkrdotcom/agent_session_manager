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
end
