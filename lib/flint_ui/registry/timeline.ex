defmodule FlintUI.Registry.Timeline do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :timeline,
      base: FlintUI.Base.Timeline,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add timeline",
      css: "styled/timeline.css",
      blocks: timeline_blocks(),
      tokens: [:color, :font, :spacing, :radius],
      related: [{:timeline_item, nav: true}],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          allow_custom: true,
          type: :any,
          doc:
            "The marker diameter and the type scale. `xs` is the tightest, for a dense activity feed,
            and `xl` is the most prominent. A number is a pixel diameter (`32` becomes `2rem`), and
            the icon inside a marker scales to half of it."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "primary",
          allow_custom: true,
          doc:
            "The marker color for `current` and `completed` events, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent."
        ),
        Prop.new(
          name: :connector_gap,
          values: ["none", "sm", "md", "lg"],
          default: "none",
          doc: "The gap between each marker and the rail. `none` runs the rail continuously
            behind the markers; `sm`, `md`, and `lg` break it around every marker."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-timeline-color",
          default: "var(--fl-tone, var(--fl-color-primary))",
          doc: "The marker fill for `current` and `completed` events, and the rail leaving them."
        ),
        Var.new(
          name: "--fl-timeline-line",
          default: "var(--fl-color-border)",
          doc: "The connector, and the edge of the default marker."
        ),
        Var.new(
          name: "--fl-timeline-marker-size",
          default: "1.5rem",
          doc: "The marker diameter, which `size` sets. A marker icon or avatar fills this box;
            the default dot is half of it."
        ),
        Var.new(
          name: "--fl-timeline-line-width",
          default: "2px",
          doc: "The thickness of the connector and the marker edge."
        ),
        Var.new(
          name: "--fl-timeline-gap",
          default: "var(--fl-spacing-md)",
          doc: "The space between events. The connector uses this gap to meet the next marker."
        )
      ],
      color_vars: [
        fill: "--fl-timeline-color"
      ]
    }
  end

  # The size scale is a literal marker-size scale; md is the root default.
  defp timeline_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"--fl-timeline-marker-size", "1.5rem"}]
          }
        ],
        overrides: %{
          "xs" => [{"--fl-timeline-marker-size", "1.25rem"}],
          "lg" => [{"--fl-timeline-marker-size", "2rem"}],
          "xl" => [{"--fl-timeline-marker-size", "2.5rem"}]
        }
      )
    ]
  end
end
