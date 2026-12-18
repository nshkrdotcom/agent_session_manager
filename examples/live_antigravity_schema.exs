schema = %{
  "type" => "object",
  "properties" => %{"answer" => %{"type" => "integer"}},
  "required" => ["answer"],
  "additionalProperties" => false
}

lane = if "--sdk" in System.argv(), do: :sdk, else: :core

case ASM.query(:antigravity, "Return 6 times 7 as answer. Do not use tools.",
       lane: lane,
       output_schema: schema
     ) do
  {:ok, %{object: %{"answer" => 42}}} -> IO.puts("Verified agy structured output on #{lane}")
  {:ok, _} -> raise "Missing or incorrect structured output"
  {:error, error} -> raise Exception.message(error)
end
