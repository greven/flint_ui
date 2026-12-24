defmodule FlintUI.Registry.Tabs do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :tabs,
      base: FlintUI.Base.Tabs,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add tabs",
      css: "styled/tabs.css",
      blocks: tabs_blocks(),
      tokens: [:color, :radius, :font, :spacing, :control, :shadow, :duration, :ease],
      slots: [],
      vars: [
        Var.new(
          name: "--fl-tabs-color",
          default: "var(--fl-color-inverted)",
          doc: "The active indicator and the focus ring."
        ),
        Var.new(
          name: "--fl-tabs-text",
          default: "var(--fl-color-text)",
          doc: "The active label color for the segmented and minimal variants.
            The outlined variant always keeps the label on the foreground text color."
        ),
        Var.new(
          name: "--fl-tabs-surface",
          default: "var(--fl-color-surface)",
          doc: "The active tab surface for the segmented and minimal variants."
        ),
        Var.new(
          name: "--fl-tabs-gap",
          default: "var(--fl-spacing-xs)",
          doc: "The distance between triggers. Raise it for composed triggers such as buttons,
            which bring their own padding and border. The segmented variant defaults it to `2px`."
        ),
        Var.new(
          name: "--fl-tabs-content-gap",
          default: "var(--fl-spacing-md)",
          doc:
            "The distance between the tab list and the panels. Set it to `0` to remove the gap."
        )
      ],
      color_vars: [
        fill: "--fl-tabs-color",
        on_text: "--fl-tabs-text"
      ],
      props: [
        Prop.new(
          name: :variant,
          values: ["outlined", "segmented", "minimal"],
          default: "outlined",
          doc: "The visual treatment of the tab list."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "neutral",
          allow_custom: true,
          doc:
            "The theme color the active state is built from, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent."
        ),
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The control size of the default triggers."
        ),
        Prop.new(
          name: :grow,
          values: [true, false],
          default: false,
          doc: "Whether the tabs share the available width. Horizontal only.
            Ignored when `scrollable` or `fadable` is set."
        ),
        Prop.new(
          name: :justify,
          values: ["start", "center", "end", "between"],
          default: "start",
          doc: "Where the tabs sit in a horizontal tab list. `between` uses space-between.
            Ignored when `grow` fills the row."
        )
      ]
    }
  end

  # The tabs size scale (xs, sm, lg, xl — md is the root default): tab metrics
  # follow the control tokens, and the tab icon size follows the icon tokens.
  defp tabs_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector:
              ~s([{marker}][data-size="{value}"] > [data-part="tablist"] > [data-part="tab"][data-tabs-tab]),
            declarations: [
              {"height", "var(--fl-control-height-{value})"},
              {"padding-inline", "var(--fl-control-padding-x-{value})"},
              {"gap", "var(--fl-control-gap-{value})"},
              {"font-size", "var(--fl-control-font-size-{value})"},
              {"line-height", "var(--fl-control-line-height-{value})"}
            ]
          },
          %{
            selector: [
              ~s|[{marker}][data-size="{value}"]|,
              ~s|> [data-part="tablist"] > [data-part="tab"][data-tabs-tab]|,
              ~s|> :is([data-element="icon"], [data-element="loading"])|
            ],
            declarations: [{"--fl-icon-size", "var(--fl-control-icon-{value})"}]
          }
        ]
      )
    ]
  end
end
