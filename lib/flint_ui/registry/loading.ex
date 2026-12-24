defmodule FlintUI.Registry.Loading do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop}

  def entry do
    %Entry{
      name: :loading,
      base: FlintUI.Base.Loading,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add loading",
      css: "styled/loading.css",
      blocks: loading_blocks(),
      tokens: [:color],
      related: [:loading_text],
      slots: [],
      color_vars: [on_text: :color],
      props: [
        Prop.new(
          name: :variant,
          values: [
            "ring",
            "ring-bg",
            "ring-dash",
            "dots-fade",
            "dots-bounce",
            "bars-scale",
            "infinity"
          ],
          default: "ring",
          doc: "The indicator shape."
        ),
        Prop.new(
          name: :color,
          values: [
            "inherit",
            "neutral",
            "info",
            "success",
            "warning",
            "danger",
            "primary"
          ],
          default: "inherit",
          allow_custom: true,
          doc: "The theme color of the indicator, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent.
            `inherit` follows the surrounding `currentColor`."
        ),
        Prop.new(
          name: :size,
          values: ["sm", "md", "lg"],
          default: "md",
          doc: "The indicator size."
        )
      ]
    }
  end

  # The size scale is a literal width and height scale.
  defp loading_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(sm md lg),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"width", "1.5rem"}, {"height", "1.5rem"}]
          }
        ],
        overrides: %{
          "sm" => [{"width", "1rem"}, {"height", "1rem"}],
          "lg" => [{"width", "2rem"}, {"height", "2rem"}]
        }
      )
    ]
  end
end
