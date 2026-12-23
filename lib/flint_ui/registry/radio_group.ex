defmodule FlintUI.Registry.RadioGroup do
  @moduledoc false

  alias FlintUI.Registry.{Entry, Prop}

  def entry do
    %Entry{
      name: :radio_group,
      base: FlintUI.Base.RadioGroup,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add radio_group",
      css: "styled/radio_group.css",
      tokens: [:color, :radius, :font, :spacing, :control, :duration, :ease],
      related: [:radio],
      props: [
        Prop.new(
          name: :orientation,
          values: ["vertical", "horizontal"],
          default: "vertical",
          doc: "The option layout. `vertical` stacks them; `horizontal` wraps them in a row."
        ),
        Prop.new(
          name: :variant,
          values: ["simple", "card"],
          default: "simple",
          doc:
            "The visual treatment forwarded to every option. `simple` is an inline radio; `card` makes each option a selectable surface."
        ),
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          forwarded_to: :radio,
          doc: "The radio size, forwarded to every option."
        ),
        Prop.new(
          name: :radius,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "sm",
          forwarded_to: :radio,
          doc: "The card radius, forwarded to every option. The indicators stay circular."
        ),
        Prop.new(
          name: :control_position,
          values: ["start", "end"],
          default: "start",
          forwarded_to: :radio,
          doc:
            "Where the circle sits relative to each option label, forwarded to every option. `end` places it at the far end of the row."
        )
      ]
    }
  end
end
