defmodule FlintUI.Registry.Calendar do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop}

  def entry do
    %Entry{
      name: :calendar,
      base: FlintUI.Base.Calendar,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add calendar",
      css: "styled/calendar.css",
      blocks: [
        Block.calendar_size(),
        Block.radius("--_fl-calendar-cell-radius", ~w(none xs sm md lg xl))
      ],
      tokens: [:color, :radius, :font, :spacing, :control, :duration, :ease],
      related: [:date_picker],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl", "fluid"],
          default: "md",
          doc: "The day cell and label scale, from the shared control scale.
            `fluid` fills the available inline width with square day cells instead of
            using a fixed cell size. The grid follows `number_of_months`."
        ),
        Prop.new(
          name: :radius,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc:
            "The corner radius of the day, month, and year cells, following the shared radius scale."
        )
      ]
    }
  end
end
