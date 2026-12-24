defmodule FlintUI.Registry.Label do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop}

  def entry do
    %Entry{
      name: :label,
      base: FlintUI.Base.Label,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add label",
      css: "styled/label.css",
      blocks: label_blocks(),
      tokens: [:color, :font, :spacing, :control],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The label size, from the shared control scale."
        )
      ]
    }
  end

  # The size scale; md is the root default, so it needs no rule.
  defp label_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"][data-label]),
            declarations: [
              {"font-size", "var(--fl-control-font-size-{value})"},
              {"line-height", "var(--fl-control-line-height-{value})"}
            ]
          }
        ]
      )
    ]
  end
end
