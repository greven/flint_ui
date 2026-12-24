defmodule FlintUI.Registry.PinInput do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :pin_input,
      base: FlintUI.Base.PinInput,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add pin_input",
      css: "styled/pin_input.css",
      blocks: pin_input_blocks(),
      primitives: [:field],
      tokens: [:color, :radius, :font, :spacing, :control, :focus, :duration, :ease],
      props: [
        Prop.new(
          name: :variant,
          primitive: :field,
          values: ["surface", "filled", "outlined"],
          default: "surface",
          doc: "The surface treatment. `surface` pairs the border with a fill, `outlined`
            keeps the border without a fill, and `filled` keeps the fill without a border."
        ),
        Prop.new(
          name: :size,
          primitive: :field,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The cell, text, and gap size, from the shared control scale."
        ),
        Prop.new(
          name: :radius,
          primitive: :field,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The corner radius of every cell, following the shared radius scale."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "primary",
          allow_custom: true,
          doc:
            "The accent of a filled cell and the focus ring, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-pin-input-color",
          default: "var(--fl-tone, var(--fl-color-primary))",
          doc: "The border of a filled cell and the focus ring."
        )
      ],
      color_vars: [
        fill: "--fl-pin-input-color"
      ]
    }
  end

  # The size scale pairs a literal cell size with a stepped font size.
  defp pin_input_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-pin_input][data-size="{value}"]),
            declarations: [
              {"--_pin-cell-size", "1.875rem"},
              {"--_pin-font-size", "var(--fl-font-size-lg)"}
            ]
          }
        ],
        overrides: %{
          "xs" => [
            {"--_pin-cell-size", "1.625rem"},
            {"--_pin-font-size", "var(--fl-font-size-md)"}
          ],
          "lg" => [
            {"--_pin-cell-size", "2.75rem"},
            {"--_pin-font-size", "var(--fl-font-size-2xl)"}
          ],
          "xl" => [
            {"--_pin-cell-size", "3rem"},
            {"--_pin-font-size", "var(--fl-font-size-3xl)"}
          ]
        }
      )
    ]
  end
end
