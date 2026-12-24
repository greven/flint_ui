defmodule FlintUI.Registry.Checkbox do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :checkbox,
      base: FlintUI.Base.Checkbox,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add checkbox",
      css: "styled/checkbox.css",
      blocks: checkbox_blocks(),
      tokens: [:color, :radius, :font, :spacing, :control, :duration, :ease],
      related: [{:checkbox_group, nav: true}],
      props: [
        Prop.new(
          name: :variant,
          values: ["simple", "card"],
          default: "simple",
          doc:
            "The visual treatment. `simple` is an inline checkbox; `card` makes the whole field a selectable surface."
        ),
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The checkbox size, from the shared control scale."
        ),
        Prop.new(
          name: :radius,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "sm",
          doc:
            "The corner radius of the box, following the shared radius scale. A card surface rounds to twice
            the box radius so it keeps the theme's card curve."
        ),
        Prop.new(
          name: :control_position,
          values: ["start", "end"],
          default: "start",
          doc:
            "Where the box sits relative to the label. `start` keeps it before the label text; `end`
            moves it to the far end of the row so the label and description read on the left."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "primary",
          allow_custom: true,
          doc:
            "The checked fill and border, a palette hue such as `pink` or `cyan`, or a raw CSS color such as
            `#1D72FE` for a one-off accent. The check mark is a neutral ink that only flips on a light fill."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-checkbox-fill",
          default: "var(--fl-color-surface)",
          doc: "The box background while unchecked."
        ),
        Var.new(
          name: "--fl-checkbox-border",
          default: "var(--fl-color-border-strong)",
          doc: "The box border while unchecked."
        ),
        Var.new(
          name: "--fl-checkbox-color",
          default: "var(--fl-color-primary)",
          doc: "The checked fill and border, and the card's checked accent."
        ),
        Var.new(
          name: "--fl-checkbox-color-content",
          default: "var(--fl-tone-on, var(--fl-color-primary-on))",
          doc: "The check mark color on the checked box."
        )
      ],
      color_vars: [
        fill: "--fl-checkbox-color",
        on_fill: "--fl-checkbox-color-content"
      ]
    }
  end

  # The size scale (xs, sm, lg, xl — md is the root default) and the radius
  # scale (none, xs, md, lg, xl — sm is the root default). The end-placement
  # grid rule is part of the size scale: it iterates the same values.
  defp checkbox_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"][data-checkbox]),
            declarations: [
              {"font-size", "var(--fl-control-font-size-{value})"},
              {"line-height", "var(--fl-control-line-height-{value})"}
            ]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-checkbox] > [data-part="label_group"] > [data-part="label"]),
            declarations: [{"gap", "var(--fl-control-gap-{value})"}]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-checkbox] > [data-part="label_group"] > [data-part="label"] > [data-part="indicator"]),
            declarations: [
              {"inline-size", "var(--fl-control-icon-{value})"},
              {"block-size", "var(--fl-control-icon-{value})"}
            ]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-checkbox] > [data-part="label_group"] > [data-part="description"]),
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
        selector: ~s([{marker}][data-radius="{value}"][data-checkbox])
      )
    ]
  end
end
