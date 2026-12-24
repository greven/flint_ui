defmodule FlintUI.Registry.Select do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :select,
      base: FlintUI.Base.Select,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add select",
      css: "styled/select.css",
      blocks: select_blocks(),
      primitives: [:field],
      tokens: [:color, :radius, :font, :spacing, :control, :field, :duration, :ease, :elevation],
      related: [:input],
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
          doc: "The control size, from `xs` to `xl`, following the shared control scale."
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
          name: "--fl-select-max-height",
          default: "20rem",
          doc: "Maximum height of the listbox. The `max_height` attribute writes it in pixels;
            the listbox scrolls when its content exceeds it."
        )
      ]
    }
  end

  # The size scale; md is the root default, so it needs no rule.
  defp select_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-select][data-size="{value}"]),
            declarations: [
              {"--_select-control-height", "var(--fl-control-height-{value})"},
              {"--_select-icon-size", "var(--fl-control-icon-{value})"},
              {"--_select-field-padding", "var(--fl-field-padding-x-{value})"}
            ]
          }
        ]
      )
    ]
  end
end
