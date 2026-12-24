defmodule FlintUI.Registry.Number do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :number,
      base: FlintUI.Base.Number,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add number",
      css: "styled/number.css",
      blocks: number_blocks(),
      tokens: [:color, :font, :duration, :ease],
      related: [:text],
      props: [
        Prop.new(
          name: :size,
          values: ~w(sm md lg xl 2xl 3xl 4xl),
          default: "md",
          doc: "The number's type size, from the shared type scale."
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
          doc: "The number's ink, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent.
            `inherit` follows the surrounding `currentColor`."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-number-font-size",
          default: "var(--fl-font-size-md)",
          doc: "The type size the `size` prop sets. Set it directly for a one-off size."
        )
      ],
      color_vars: [on_text: :color]
    }
  end

  # The number size scale follows the font size tokens (sm, lg, xl, 2xl, 3xl,
  # 4xl — xs and md are not part of the display scale).
  defp number_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(sm lg xl 2xl 3xl 4xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"--fl-number-font-size", "var(--fl-font-size-{value})"}]
          }
        ]
      )
    ]
  end
end
