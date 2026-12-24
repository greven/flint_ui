defmodule FlintUI.Registry.Pagination do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Prop, Var}

  @colors ["neutral", "info", "success", "warning", "danger", "primary"]
  @variants ["solid", "soft", "subtle", "surface", "outline", "ghost", "link"]

  def entry do
    %Entry{
      name: :pagination,
      base: FlintUI.Base.Pagination,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add pagination",
      css: "styled/pagination.css",
      blocks: pagination_blocks(),
      primitives: [:control],
      tokens: [:color, :radius, :font, :spacing, :control, :duration, :ease],
      dependencies: [:icon],
      slots: [],
      props: [
        Prop.new(
          name: :variant,
          primitive: :control,
          values: @variants,
          default: "ghost",
          doc: "The visual treatment of the inactive page controls."
        ),
        Prop.new(
          name: :active_variant,
          primitive: :control,
          state: "on",
          values: @variants,
          default: "solid",
          doc: "The visual treatment of the current page control."
        ),
        Prop.new(
          name: :color,
          primitive: :control,
          values: @colors,
          default: "neutral",
          allow_custom: true,
          doc:
            "The theme color the inactive controls are built from, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent."
        ),
        Prop.new(
          name: :active_color,
          primitive: :control,
          values: @colors,
          default: "primary",
          allow_custom: true,
          doc: "The theme color of the current page control. Accepts the same roles, palette hues,
            and raw colors as `color`."
        ),
        Prop.new(
          name: :size,
          primitive: :control,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The control size."
        ),
        Prop.new(
          name: :radius,
          primitive: :control,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc:
            "The corner radius, from `none` for square corners to `xl`, following the shared radius scale."
        ),
        Prop.new(
          name: :justify,
          values: ["start", "center", "end", "between"],
          default: "center",
          doc:
            "Where the controls sit in the available width. `center` suits page-level pagination;
            `end` suits a table footer."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :prev_icon,
          type: :string,
          default: "fl-icon-chevron-left",
          doc: "The icon class for the previous control."
        ),
        Attr.new(
          name: :next_icon,
          type: :string,
          default: "fl-icon-chevron-right",
          doc: "The icon class for the next control."
        ),
        Attr.new(
          name: :ellipsis_icon,
          type: :string,
          default: nil,
          doc: "An icon class for the skipped-range marker. Falls back to `…`."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-pagination-gap",
          default: "var(--fl-spacing-xs)",
          doc: "The space between the page controls."
        ),
        Var.new(
          name: "--fl-pagination-ellipsis-color",
          default: "var(--fl-color-text-muted)",
          doc: "The color of the decorative skipped-range marker."
        )
      ],
      color_vars: [
        fill: "--fl-control-color",
        on_fill: "--fl-control-color-content",
        on_text: "--fl-control-text"
      ],
      active_color: %{
        prop: :active_color,
        vars: [
          fill: "--fl-control-active-color",
          on_fill: "--fl-control-active-color-content",
          on_text: "--fl-control-active-text",
          soft: "--fl-control-active-soft",
          soft_border: "--fl-control-active-soft-border"
        ]
      }
    }
  end

  # The size scale sizes the ellipsis like the page controls.
  defp pagination_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"] [data-part="ellipsis"]),
            declarations: [
              {"min-inline-size", "var(--fl-control-height-{value})"},
              {"block-size", "var(--fl-control-height-{value})"},
              {"font-size", "var(--fl-control-font-size-{value})"},
              {"line-height", "var(--fl-control-line-height-{value})"}
            ]
          }
        ]
      )
    ]
  end
end
