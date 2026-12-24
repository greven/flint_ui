defmodule FlintUI.Registry.Alert do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :alert,
      base: FlintUI.Base.Alert,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add alert",
      css: "styled/alert.css",
      blocks: alert_blocks(),
      tokens: [:color, :radius, :font, :shadow, :spacing, :duration, :ease],
      dependencies: [:icon],
      slots: [],
      props: [
        Prop.new(
          name: :variant,
          values: ~w(solid soft outline),
          default: "soft",
          doc:
            "The visual emphasis of the alert. `soft` is the default tinted surface with the faint matching edge,
            `outline` keeps the tint with the role's full-strength edge, and `solid` fills the alert with the role color."
        ),
        Prop.new(
          name: :color,
          values: ~w(neutral info success warning danger primary),
          default: nil,
          allow_custom: true,
          doc:
            "The theme color the variant is built from, a palette hue such as `pink` or `cyan`, or a raw CSS color such as
            `#1D72FE` for a one-off accent. Defaults to the `intent` when set, otherwise `neutral`."
        ),
        Prop.new(
          name: :spacing,
          values: ~w(xs sm md lg xl),
          default: "md",
          doc: "The internal spacing of the alert."
        ),
        Prop.new(
          name: :shadow,
          values: [true, false],
          default: true,
          doc: "Draws the alert's outer elevation."
        ),
        Prop.new(
          name: :border,
          values: ~w(solid dashed none),
          default: "solid",
          doc:
            "The edge treatment. `solid` is the default, `dashed` keeps the variant's color with a dashed stroke,
            and `none` removes the edge while keeping the variant's surface."
        ),
        Prop.new(
          name: :background,
          values: [true, false],
          default: true,
          doc:
            "Whether the alert paints its surface. Set false to keep the border and elevation over a transparent
            background; the label falls back to the role text."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :show_icon,
          type: :boolean,
          default: true,
          doc: "Whether to render the default icon selected by `intent`.
            An explicit `:icon` slot always renders."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-alert-color",
          default: "var(--fl-color-inverted)",
          doc:
            "The solid fill, the outline border, and the source for tinted surfaces and borders."
        ),
        Var.new(
          name: "--fl-alert-color-content",
          default: "var(--fl-color-text-inverted)",
          doc: "The label color on the solid fill."
        ),
        Var.new(
          name: "--fl-alert-text",
          default: "var(--fl-alert-color)",
          doc:
            "The label color on tinted variants and alerts without a background, it maps to the role's `-on-soft` token.
            The body derives a slightly muted mix from it."
        ),
        Var.new(
          name: "--fl-alert-soft",
          default: "color-mix(in oklab, var(--fl-alert-color) 10%, var(--fl-color-surface))",
          doc: "The tinted surface behind soft alerts; roles map it to the role's `-soft` token.
            `--fl-alert-soft-elevated` derives the next step for nested controls."
        ),
        Var.new(
          name: "--fl-alert-soft-elevated",
          default: "color-mix(in oklab, var(--fl-alert-color) 12%, var(--fl-alert-soft))",
          doc:
            "The tint one step above the soft surface. Nested controls read it as their elevated tone,
            and a surface control on a soft alert uses it as its fill so it lifts off
            without leaving the alert's color."
        ),
        Var.new(
          name: "--fl-alert-soft-border",
          default:
            "color-mix(in oklab, var(--fl-alert-color) var(--fl-border-strength-soft), var(--fl-color-surface))",
          doc:
            "The faint matching border for soft alerts; roles map it to the role's `-soft-border` token.
            Outline uses the full role edge instead. A raw color falls back to the soft border-strength mix."
        )
      ],
      color_vars: [
        fill: "--fl-alert-color",
        on_fill: "--fl-alert-color-content",
        on_text: "--fl-alert-text"
      ]
    }
  end

  # The spacing scale: block padding follows the size token, inline padding
  # adds one base step (except xs), and the gap steps by half steps.
  defp alert_blocks do
    [
      Block.new(
        prop: :spacing,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-spacing="{value}"]),
            declarations: [
              {"--fl-alert-padding-block", "var(--fl-spacing-{value})"},
              {"--fl-alert-padding-inline",
               "calc(var(--fl-spacing-{value}) + var(--fl-spacing))"},
              {"--fl-alert-gap", "calc(var(--fl-spacing) * 2)"}
            ]
          }
        ],
        overrides: %{
          "xs" => [
            {"--fl-alert-padding-inline", "calc(var(--fl-spacing-xs))"},
            {"--fl-alert-gap", "calc(var(--fl-spacing) * 1)"}
          ],
          "sm" => [{"--fl-alert-gap", "calc(var(--fl-spacing) * 1.5)"}],
          "lg" => [{"--fl-alert-gap", "calc(var(--fl-spacing) * 2.5)"}],
          "xl" => [{"--fl-alert-gap", "calc(var(--fl-spacing) * 3)"}]
        }
      )
    ]
  end
end
