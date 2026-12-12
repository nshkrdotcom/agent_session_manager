defmodule ASM.Options.Codex do
  @moduledoc """
  Codex exec provider-specific option schema.
  """

  @reasoning_efforts [:none, :minimal, :low, :medium, :high, :xhigh, :max, :ultra, :persistent]
  @efforts_by_name Map.new(@reasoning_efforts, &{Atom.to_string(&1), &1})

  @doc false
  @spec reasoning_atom(atom() | String.t()) :: atom()
  def reasoning_atom(value) when is_atom(value), do: value

  def reasoning_atom(value) when is_binary(value) do
    Map.get(@efforts_by_name, value |> String.trim() |> String.downcase())
  end

  @spec schema() :: keyword()
  def schema do
    [
      model: [type: :string],
      system_prompt: [type: {:or, [:string, nil]}, default: nil],
      reasoning_effort: [
        type:
          {:or,
           [
             {:in, @reasoning_efforts},
             :string,
             nil
           ]},
        default: nil
      ],
      provider_backend: [
        type: {:or, [{:in, [:openai, :oss, :model_provider]}, :string, nil]},
        default: nil
      ],
      model_provider: [type: {:or, [:string, nil]}, default: nil],
      oss_provider: [type: {:or, [:string, nil]}, default: nil],
      skip_git_repo_check: [type: :boolean, default: false],
      app_server: [type: :boolean, default: false],
      host_tools: [
        type: {:custom, ASM.Options, :validate_passthrough_list, [:host_tools]},
        default: []
      ],
      dynamic_tools: [
        type: {:custom, ASM.Options, :validate_passthrough_list, [:dynamic_tools]},
        default: []
      ],
      reviewed_approval: [
        type: {:custom, ASM.Options, :validate_passthrough_map, [:reviewed_approval]},
        default: nil
      ],
      additional_directories: [type: {:list, :string}, default: []],
      # Allow a Codex model newer than the shared registry to pass through to
      # the CLI `--model` (default false = require a registered model).
      allow_unknown_model: [type: :boolean, default: false]
    ]
  end
end
