defmodule FlintUI.Registry.DatePicker do
  @moduledoc false

  alias FlintUI.Registry.{Entry, Prop}

  def entry do
    %Entry{
      name: :date_picker,
      base: FlintUI.Base.DatePicker,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add date_picker",
      css: "styled/date_picker.css",
      primitives: [:field],
      tokens: [:color, :radius, :font, :spacing, :control, :field, :duration, :ease],
      related: [:calendar, :known_date],
      dependencies: [:calendar],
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
          doc:
            "The trigger size from the shared control scale. The popup calendar follows the same scale."
        ),
        Prop.new(
          name: :radius,
          primitive: :field,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The corner radius of the trigger field, following the shared radius scale."
        )
      ]
    }
  end
end
