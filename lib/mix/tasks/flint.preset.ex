defmodule Mix.Tasks.Flint.Preset do
  @shortdoc "Generates a shareable theme preset code"

  @moduledoc """
  Encodes theme builder choices into a short preset code.

      mix flint.preset
      mix flint.preset --theme mono --scheme dark --size lg --primary violet

  The code is meant for the `preset` query parameter on the themes page:

      /themes?preset=CODE

  Any omitted field uses its default. The task prints only the code, so it can
  be captured in a script.
  """

  use Mix.Task

  alias FlintUI.Preset

  @switches [
    scheme: :string,
    theme: :string,
    icon_set: :string,
    radius: :string,
    size: :string,
    button_variant: :string,
    button_depth: :string,
    button_uppercase: :string,
    card_variant: :string,
    card_depth: :string,
    input_variant: :string,
    primary: :string,
    neutral: :string,
    success: :string,
    info: :string,
    warning: :string,
    danger: :string,
    body_font: :string,
    heading_font: :string,
    code_font: :string
  ]

  @impl Mix.Task
  def run(args) do
    {opts, argv} = OptionParser.parse!(args, strict: @switches)

    if argv != [] do
      Mix.raise("Unexpected arguments: #{Enum.join(argv, " ")}")
    end

    settings =
      Map.new(opts, fn {field, value} ->
        unless Preset.valid_value?(field, value) do
          option = field |> Atom.to_string() |> String.replace("_", "-")

          Mix.raise(
            "Invalid --#{option} value #{inspect(value)}. " <>
              "Expected one of: #{Enum.join(Preset.values(field), ", ")}."
          )
        end

        {field, value}
      end)

    Mix.shell().info(Preset.encode(settings))
  end
end
