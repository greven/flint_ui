defmodule FlintUI.Registry.Switch do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :switch,
      base: FlintUI.Base.Switch,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add switch",
      css: "styled/switch.css",
      blocks: switch_blocks(),
      tokens: [:color, :radius, :font, :spacing, :control, :duration, :ease],
      related: [{:checkbox, nav: false}, {:switch_group, nav: true}],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The switch size, from the shared control scale."
        ),
        Prop.new(
          name: :control_position,
          values: ["start", "end"],
          default: "start",
          doc:
            "Where the track sits relative to the label. `start` keeps it before the label text;
            `end` moves it to the far end of the row so the label and description read on the left."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "primary",
          allow_custom: true,
          doc: "The on track fill and border, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-switch-fill",
          default: "var(--fl-color-border-strong)",
          doc: "The track background while the switch is off."
        ),
        Var.new(
          name: "--fl-switch-border",
          default: "var(--fl-color-border-strong)",
          doc: "The track border while the switch is off."
        ),
        Var.new(
          name: "--fl-switch-thumb",
          default: "var(--fl-color-surface)",
          doc: "The thumb color while the switch is off."
        ),
        Var.new(
          name: "--fl-switch-color",
          default: "var(--fl-color-primary)",
          doc: "The track fill and border while the switch is on."
        ),
        Var.new(
          name: "--fl-switch-color-content",
          default: "var(--fl-tone-on, var(--fl-color-primary-on))",
          doc: "The thumb color on the on track."
        )
      ],
      color_vars: [
        fill: "--fl-switch-color",
        on_fill: "--fl-switch-color-content"
      ]
    }
  end

  # The size scale (xs, sm, lg, xl — md is the root default): root font,
  # label-group column gap, and label gap iterate the same values.
  defp switch_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"][data-switch]),
            declarations: [
              {"font-size", "var(--fl-control-font-size-{value})"},
              {"line-height", "var(--fl-control-line-height-{value})"}
            ]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-switch] > [data-part="label_group"]),
            declarations: [{"column-gap", "var(--fl-control-gap-{value})"}]
          },
          %{
            selector:
              ~s([{marker}][data-size="{value}"][data-switch] > [data-part="label_group"] > [data-part="label"]),
            declarations: [{"gap", "var(--fl-control-gap-{value})"}]
          }
        ]
      )
    ]
  end
end
