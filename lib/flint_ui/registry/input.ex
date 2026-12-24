defmodule FlintUI.Registry.Input do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :input,
      base: FlintUI.Base.Input,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add input",
      css: "styled/input.css",
      blocks: input_blocks(),
      primitives: [:field],
      tokens: [:color, :radius, :font, :spacing, :control, :field, :duration, :ease],
      related: [:textarea],
      props: [
        Prop.new(
          name: :variant,
          primitive: :field,
          values: ["surface", "filled", "outlined"],
          default: "surface",
          doc:
            "The surface treatment. `surface` pairs the border with a fill, `outlined` keeps the border
            without a fill, and `filled` keeps the fill without a border."
        ),
        Prop.new(
          name: :size,
          primitive: :field,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          allow_custom: true,
          type: :any,
          doc: "The control size, from `xs` to `xl`, or a number for the native `size` attribute
            (a character width on text inputs, a row count on a listbox select)."
        ),
        Prop.new(
          name: :radius,
          primitive: :field,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The corner radius of the control, from `none` for square corners to `xl`,
            following the shared radius scale."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-input-check",
          default: "var(--fl-color-primary)",
          doc: "The checked checkbox fill and border."
        ),
        Var.new(
          name: "--fl-input-check-content",
          default: "var(--fl-tone-on, var(--fl-color-text-inverted))",
          doc: "The check mark color on the checked checkbox."
        )
      ]
    }
  end

  # The size scale (xs, sm, lg, xl — md is the root default): the root field
  # padding and clear-button size, the outer addon chrome, and the checkbox-type
  # indicator all iterate the same values.
  defp input_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"][data-input]),
            declarations: [
              {"--_input-field-padding", "var(--fl-field-padding-x-{value})"},
              {"--_input-clear-size", "var(--fl-control-icon-{value})"}
            ]
          },
          %{
            selector: [
              ~s|[{marker}][data-size="{value}"][data-input]|,
              ~s|> [data-part="row"]|,
              ~s|> :is([data-part="outer_prefix"],|,
              ~s|[data-part="outer_suffix"])|
            ],
            declarations: [
              {"--_input-addon-padding", "var(--fl-field-padding-x-{value})"},
              {"min-block-size", "var(--fl-control-height-{value})"},
              {"font-size", "var(--fl-control-font-size-{value})"},
              {"line-height", "var(--fl-control-line-height-{value})"}
            ]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-input][data-type="checkbox"] [data-part="indicator"]),
            declarations: [
              {"inline-size", "var(--fl-control-icon-{value})"},
              {"block-size", "var(--fl-control-icon-{value})"}
            ]
          }
        ]
      )
    ]
  end
end
