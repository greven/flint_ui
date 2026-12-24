defmodule FlintUI.Registry.Progress do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :progress,
      base: FlintUI.Base.Progress,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add progress",
      css: "styled/progress.css",
      blocks: progress_blocks(),
      tokens: [:color, :radius, :font, :spacing, :duration, :ease],
      related: [
        {:loading, nav: false},
        {:progress_group, nav: true},
        {:progress_ring, nav: true}
      ],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc:
            "The track thickness and status text size. `xs` is 2px, `sm` 4px, `md` 8px, `lg` 12px, and `xl` 16px."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "primary",
          allow_custom: true,
          doc:
            "The fill color, a palette hue such as `pink` or `cyan`, or a raw CSS color such as `#1D72FE` for a one-off accent.
            The track stays neutral."
        ),
        Prop.new(
          name: :radius,
          values: ["none", "xs", "sm", "md", "lg", "xl", "full"],
          default: "full",
          doc:
            "The corner radius of the track, from `none` for square corners to `xl`, or `full` for rounded ends."
        ),
        Prop.new(
          name: :striped,
          values: [true, false],
          default: false,
          doc:
            "Whether the fill carries a static diagonal stripe overlay. Use `animated` for moving stripes."
        ),
        Prop.new(
          name: :animated,
          values: [true, false],
          default: false,
          doc:
            "Whether the stripe pattern scrolls. Implies the stripe pattern, so `striped` is not required."
        ),
        Prop.new(
          name: :indeterminate,
          values: ["carousel", "swing", "elastic"],
          default: "carousel",
          doc:
            "The motion used while the bar is indeterminate: a bar that travels forward, swings between the ends,
            or stretches and shrinks. Ignored when `value` is set; whether the bar is indeterminate is decided
            by omitting `value`."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-progress-color",
          default: "var(--fl-color-primary)",
          doc: "The filled part of the track."
        ),
        Var.new(
          name: "--fl-progress-track",
          default: "var(--fl-color-surface-strong)",
          doc: "The unfilled part of the track."
        ),
        Var.new(
          name: "--fl-progress-height",
          default: "0.5rem",
          doc:
            "The thickness of the track, which the `size` prop sets. A vertical bar uses it as its width."
        )
      ],
      color_vars: [
        fill: "--fl-progress-color"
      ]
    }
  end

  # Progress scales: the bar height is a literal scale, the label font steps
  # (xs/sm share the xs tokens, lg reuses sm, xl steps to md), and the track
  # radius covers all seven steps including full.
  defp progress_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"][data-progress]),
            declarations: [
              {"--fl-progress-height", "0.5rem"},
              {"font-size", "var(--fl-font-size-sm)"},
              {"line-height", "var(--fl-line-height-sm)"}
            ]
          }
        ],
        overrides: %{
          "xs" => [
            {"--fl-progress-height", "0.125rem"},
            {"font-size", "var(--fl-font-size-xs)"},
            {"line-height", "var(--fl-line-height-xs)"}
          ],
          "sm" => [
            {"--fl-progress-height", "0.25rem"},
            {"font-size", "var(--fl-font-size-xs)"},
            {"line-height", "var(--fl-line-height-xs)"}
          ],
          "lg" => [
            {"--fl-progress-height", "0.75rem"},
            {"font-size", "var(--fl-font-size-sm)"},
            {"line-height", "var(--fl-line-height-sm)"}
          ],
          "xl" => [
            {"--fl-progress-height", "1rem"},
            {"font-size", "var(--fl-font-size-md)"},
            {"line-height", "var(--fl-line-height-md)"}
          ]
        }
      ),
      Block.new(
        prop: :radius,
        values: ~w(none xs sm md lg xl full),
        rules: [
          %{
            selector: ~s([{marker}][data-radius="{value}"][data-progress] > [data-part="track"]),
            declarations: [{"border-radius", "var(--fl-radius-{value})"}]
          }
        ],
        overrides: %{"none" => [{"border-radius", "0"}]}
      )
    ]
  end
end
