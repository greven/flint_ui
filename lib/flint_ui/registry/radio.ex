defmodule FlintUI.Registry.Radio do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :radio,
      base: FlintUI.Base.Radio,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add radio",
      css: "styled/radio.css",
      blocks: radio_blocks(),
      tokens: [:color, :radius, :font, :spacing, :control, :duration, :ease],
      related: [{:radio_group, nav: true}],
      props: [
        Prop.new(
          name: :variant,
          values: ["simple", "card"],
          default: "simple",
          doc: "The visual treatment. `simple` is an inline radio; `card` makes the whole field a
            selectable surface."
        ),
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The radio size, from the shared control scale."
        ),
        Prop.new(
          name: :radius,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "sm",
          doc:
            "The corner radius of the card, following the shared radius scale; the card rounds to twice
            the value so it keeps the theme's card curve. The radio indicator stays circular."
        ),
        Prop.new(
          name: :control_position,
          values: ["start", "end"],
          default: "start",
          doc:
            "Where the circle sits relative to the label. `start` keeps it before the label text; `end`
            moves it to the far end of the row so the label and description read on the left."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "primary",
          allow_custom: true,
          doc: "The selected fill and border, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-radio-fill",
          default: "var(--fl-color-surface)",
          doc: "The circle background while unselected."
        ),
        Var.new(
          name: "--fl-radio-border",
          default: "var(--fl-color-border-strong)",
          doc: "The circle border while unselected."
        ),
        Var.new(
          name: "--fl-radio-color",
          default: "var(--fl-color-primary)",
          doc: "The selected fill and border, and the card's selected accent."
        ),
        Var.new(
          name: "--fl-radio-color-content",
          default: "var(--fl-tone-on, var(--fl-color-primary-on))",
          doc: "The dot color on the selected circle."
        )
      ],
      color_vars: [
        fill: "--fl-radio-color",
        on_fill: "--fl-radio-color-content"
      ]
    }
  end

  # The size scale (xs, sm, lg, xl — md is the root default) and the radius
  # scale (none, xs, md, lg, xl — sm is the root default). The end-placement
  # grid rule iterates the same values as the size scale.
  defp radio_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"][data-radio]),
            declarations: [
              {"font-size", "var(--fl-control-font-size-{value})"},
              {"line-height", "var(--fl-control-line-height-{value})"}
            ]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-radio] > [data-part="label_group"] > [data-part="label"]),
            declarations: [{"gap", "var(--fl-control-gap-{value})"}]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-radio] > [data-part="label_group"] > [data-part="label"] > [data-part="indicator"]),
            declarations: [
              {"inline-size", "var(--fl-control-icon-{value})"},
              {"block-size", "var(--fl-control-icon-{value})"}
            ]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-radio] > [data-part="label_group"] > [data-part="description"]),
            declarations: [
              {"padding-inline-start",
               "calc(var(--fl-control-icon-{value}) + var(--fl-control-gap-{value}))"}
            ]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-variant][data-control-position="end"] > [data-part="label_group"]),
            declarations: [
              {"grid-template-columns", "minmax(0, 1fr) var(--fl-control-icon-{value})"},
              {"column-gap", "var(--fl-control-gap-{value})"}
            ]
          }
        ]
      ),
      Block.radius("--fl-control-radius", ~w(none xs md lg xl),
        selector: ~s([{marker}][data-radius="{value}"][data-radio])
      )
    ]
  end
end
