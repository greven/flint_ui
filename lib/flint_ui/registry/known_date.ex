defmodule FlintUI.Registry.KnownDate do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop}

  def entry do
    %Entry{
      name: :known_date,
      base: FlintUI.Base.KnownDate,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add known_date",
      css: "styled/known_date.css",
      blocks: known_date_blocks(),
      primitives: [:field],
      tokens: [:color, :radius, :font, :spacing, :control, :field, :duration, :ease],
      related: [:input, :textarea],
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
          doc: "The part label and input size, from the shared control scale.
            The field widths follow the part labels."
        ),
        Prop.new(
          name: :radius,
          primitive: :field,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The corner radius of the part inputs, from `none` for square corners to `xl`,
            following the shared radius scale."
        )
      ]
    }
  end

  # The size scale sets the field padding; md is the root default.
  defp known_date_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"][data-known_date]),
            declarations: [{"--_known-date-padding", "var(--fl-field-padding-x-{value})"}]
          }
        ]
      )
    ]
  end
end
