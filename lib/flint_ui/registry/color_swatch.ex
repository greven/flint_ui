defmodule FlintUI.Registry.ColorSwatch do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :color_swatch,
      base: FlintUI.Base.ColorSwatch,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add color_swatch",
      css: "styled/color_swatch.css",
      blocks: color_swatch_blocks(),
      tokens: [:color, :radius],
      related: [:copy_button],
      dependencies: [:tooltip],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          allow_custom: true,
          type: :any,
          doc:
            "The swatch edge length, from `xs` to `xl`, or a number of pixels converted to rem (`40` becomes `2.5rem`)."
        ),
        Prop.new(
          name: :radius,
          values: ["none", "xs", "sm", "md", "lg", "xl", "full"],
          default: "md",
          doc:
            "The corner radius, from `none` for square corners to `xl`, following the shared radius scale. Use `full` for a circle."
        ),
        Prop.new(
          name: :bordered,
          values: [true, false],
          default: false,
          doc:
            "Whether the swatch shows a hairline border in a slightly darker shade of its color, so light colors keep a visible edge."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :tooltip,
          type: :any,
          default: false,
          doc:
            "Whether to wrap the swatch in a tooltip that shows its value on hover and focus. Set `tooltip`
            for the default `top` placement, or pass a side (`top`, `right`, `bottom`, `left`) to prefer one.
            The tooltip shows `value`, or `color` when `value` is not set; it is skipped when neither is present."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-color-swatch-color",
          default: nil,
          doc:
            "The swatch color, written inline from the `color` attribute. The background reads it, and the
            `bordered` border derives a darker shade from it. Override it to recolor a swatch from CSS."
        ),
        Var.new(
          name: "--fl-color-swatch-size",
          default: "1.25rem",
          doc: "The swatch edge length. Set by `size`; a numeric `size` writes this input
            directly as rem, and the `xs`..`xl` steps override it from the theme."
        )
      ]
    }
  end

  # Color swatch scales: the swatch size is a literal scale, and the radius
  # covers seven steps including full.
  defp color_swatch_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"--fl-color-swatch-size", "1.25rem"}]
          }
        ],
        overrides: %{
          "xs" => [{"--fl-color-swatch-size", "0.75rem"}],
          "sm" => [{"--fl-color-swatch-size", "1rem"}],
          "lg" => [{"--fl-color-swatch-size", "1.5rem"}],
          "xl" => [{"--fl-color-swatch-size", "2rem"}]
        }
      ),
      Block.radius("--_swatch-radius", ~w(none xs sm md lg xl full))
    ]
  end
end
