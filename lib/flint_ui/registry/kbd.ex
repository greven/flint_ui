defmodule FlintUI.Registry.Kbd do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop}

  def entry do
    %Entry{
      name: :kbd,
      base: FlintUI.Base.Kbd,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add kbd",
      css: "styled/kbd.css",
      blocks: kbd_blocks(),
      tokens: [:color, :radius, :font, :shadow, :control],
      slots: [],
      props: [
        Prop.new(
          name: :variant,
          values: ["raised", "subtle", "outline", "inherit"],
          default: "raised",
          doc: "The key treatment. `raised` is a keycap with a heavier bottom edge,
            `subtle` is a soft tinted key with a faint edge,
            `outline` is a flat key with a full border, and `inherit` tints the key
            from the surrounding text color so it melds into any surface."
        ),
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The key size. The font and the cap scale together,
            so the padding stays proportional."
        )
      ],
      vars: []
    }
  end

  # The kbd size scale is a literal scale: font sizes are per-value values,
  # with md as the template default.
  defp kbd_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"font-size", "var(--fl-control-font-size-md)"}]
          }
        ],
        overrides: %{
          "xs" => [{"font-size", "0.625rem"}],
          "sm" => [{"font-size", "var(--fl-font-size-xs)"}],
          "lg" => [{"font-size", "var(--fl-font-size-md)"}],
          "xl" => [{"font-size", "var(--fl-font-size-xl)"}]
        }
      )
    ]
  end
end
