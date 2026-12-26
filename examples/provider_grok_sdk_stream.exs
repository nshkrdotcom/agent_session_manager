Code.require_file("common.exs", __DIR__)

config =
  ASM.Examples.Common.example_config!(
    Path.basename(__ENV__.file),
    "Run the Grok CLI through ASM's SDK lane backed by grok_cli_sdk.",
    "Reply with exactly: GROK_ASM_SDK_OK",
    provider_sdk?: true
  )

ASM.Examples.Common.assert_provider!(config, :grok)
ASM.Examples.Common.ensure_provider_sdk_loaded!(:grok, cli_path: Keyword.get(config.session_opts, :cli_path))

session = ASM.Examples.Common.start_session!(%{config | session_opts: Keyword.put(config.session_opts, :lane, :sdk)})

try do
  IO.puts("provider=#{config.provider}")
  IO.puts("session_id=#{ASM.session_id(session)}")
  IO.puts("prompt=#{inspect(config.prompt)}")
  IO.puts("")

  %{events: events, result: result} =
    ASM.Examples.Common.stream_to_result!(session, config.prompt)

  IO.puts("event_count=#{length(events)}")
  ASM.Examples.Common.print_result_summary(result, label: "grok_sdk")

  ASM.Examples.Common.assert_result_text_for_smoke!(config, result, "GROK_ASM_SDK_OK",
    label: "grok sdk result"
  )
after
  _ = ASM.stop_session(session)
end

