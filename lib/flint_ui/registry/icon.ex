defmodule FlintUI.Registry.Icon do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :icon,
      base: FlintUI.Base.Icon,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add icon",
      css: "styled/icon.css",
      blocks: icon_blocks(),
      tokens: [:color, :control],
      slots: [],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          allow_custom: true,
          type: :any,
          doc:
            "The icon size, from `xs` to `xl` on the control icon scale, or a number of pixels converted to rem (`40` becomes `2.5rem`)."
        ),
        Prop.new(
          name: :variant,
          values: ["ghost", "soft", "subtle", "solid", "outline"],
          default: "ghost",
          doc:
            "The tile behind the icon. `ghost` keeps the plain icon with no background, `soft` adds a
            translucent tint, `subtle` adds a tinted fill with a matching border like the badge's
            subtle variant, `solid` fills the tile with the color, and `outline` draws a colored edge
            with no fill."
        ),
        Prop.new(
          name: :shape,
          values: ["square", "rounded", "circle"],
          default: "rounded",
          doc: "The tile shape. `square` has no corner radius, `rounded` uses the large radius,
            and `circle` is fully round. Only applies when `variant` is not `ghost`."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "neutral",
          allow_custom: true,
          doc:
            "The color the tile is built from, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent. Only applies when `variant` is not `ghost`."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-icon-size",
          default: "var(--fl-control-icon-md)",
          doc: "The icon box. Icon sets that read this variable, such as the docs' Lucide plugin,
            follow the selected `size`; a numeric `size` writes this input directly."
        ),
        Var.new(
          name: "--fl-icon-padding",
          default: "calc(var(--fl-icon-size) * 0.75)",
          doc: "The padding around the glyph in the tile.
            The tile grows from the icon size by this padding."
        ),
        Var.new(
          name: "--fl-icon-color",
          default: "var(--fl-tone, var(--fl-color-inverted))",
          doc: "The tile fill for solid and outline variants,
            and the tint source for the soft variant."
        ),
        Var.new(
          name: "--fl-icon-content",
          default: "var(--fl-tone-on, var(--fl-color-text-inverted))",
          doc: "The glyph color on a solid tile."
        ),
        Var.new(
          name: "--fl-icon-text",
          default: "var(--fl-tone-text, var(--fl-color-text-toned))",
          doc: "The glyph color on soft and outline tiles."
        )
      ],
      color_vars: [
        fill: "--fl-icon-color",
        on_fill: "--fl-icon-content",
        on_text: "--fl-icon-text"
      ]
    }
  end

  # The icon size scale follows the control icon tokens.
  defp icon_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"--fl-icon-size", "var(--fl-control-icon-{value})"}]
          }
        ]
      )
    ]
  end
end
