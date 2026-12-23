defmodule FlintUI.Registry.NumberInput do
  @moduledoc false

  alias FlintUI.Registry.{Entry, Prop, Var}

  def entry do
    %Entry{
      name: :number_input,
      base: FlintUI.Base.NumberInput,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add number_input",
      css: "styled/number_input.css",
      primitives: [:field],
      tokens: [:color, :radius, :font, :spacing, :control, :field, :duration, :ease],
      related: [{:input, nav: false}],
      props: [
        Prop.new(
          name: :variant,
          primitive: :field,
          values: ["surface", "filled", "outlined"],
          default: "surface",
          doc:
            "The surface treatment. `surface` pairs the border with a fill, `outlined` keeps the border without a fill, and `filled` keeps the fill without a border."
        ),
        Prop.new(
          name: :size,
          primitive: :field,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The control and stepper size, from the shared control scale."
        ),
        Prop.new(
          name: :radius,
          primitive: :field,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc:
            "The corner radius of the control, from `none` for square corners to `xl`, following the shared radius scale."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "neutral",
          allow_custom: true,
          doc:
            "The stepper icon color, a palette hue such as `pink` or `cyan`, or a raw CSS color such as `#1D72FE`. It does not tint the field border or focus ring."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-number-input-control",
          default: "var(--fl-color-text-toned)",
          doc: "The stepper icon color."
        ),
        Var.new(
          name: "--fl-number-input-control-hover",
          default: "var(--fl-color-surface-subtle)",
          doc: "The stepper hover background."
        ),
        Var.new(
          name: "--fl-number-input-divider",
          default: "var(--fl-color-border-subtle)",
          doc: "The divider inside a vertical stepper split."
        )
      ],
      color_vars: [
        fill: "--fl-number-input-control"
      ]
    }
  end
end
