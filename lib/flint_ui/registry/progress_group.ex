defmodule FlintUI.Registry.ProgressGroup do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :progress_group,
      base: FlintUI.Base.ProgressGroup,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add progress_group",
      css: "styled/progress_group.css",
      blocks: progress_group_blocks(),
      tokens: [:color, :radius, :font, :spacing, :duration, :ease],
      related: [:progress],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The track thickness, legend text size, and dot size. `xs` is 2px, `sm` 4px,
            `md` 8px, `lg` 12px, and `xl` 16px."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "primary",
          allow_custom: true,
          doc:
            "The fallback color for segments that do not set their own, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE`. The track stays neutral."
        ),
        Prop.new(
          name: :radius,
          values: ["none", "xs", "sm", "md", "lg", "xl", "full"],
          default: "full",
          doc: "The corner radius of the track, from `none` for square corners to `xl`,
            or `full` for rounded ends."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-progress-group-color",
          default: "var(--fl-color-primary)",
          doc: "The fallback segment color."
        ),
        Var.new(
          name: "--fl-progress-group-track",
          default: "var(--fl-color-surface-strong)",
          doc: "The unfilled part of the track."
        ),
        Var.new(
          name: "--fl-progress-group-height",
          default: "0.5rem",
          doc: "The thickness of the track, which the `size` prop sets.
            A vertical group uses it as its width."
        ),
        Var.new(
          name: "--fl-progress-group-dot-size",
          default: "0.5rem",
          doc: "The diameter of the legend dot. The `size` prop sets it."
        )
      ],
      color_vars: [
        fill: "--fl-progress-group-color"
      ]
    }
  end

  # Progress group scales: bar height and dot size are literal scales, the
  # label font steps like progress, and the track radius covers seven steps.
  defp progress_group_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"][data-progress_group]),
            declarations: [
              {"--fl-progress-group-height", "0.5rem"},
              {"--fl-progress-group-dot-size", "0.5rem"},
              {"font-size", "var(--fl-font-size-sm)"},
              {"line-height", "var(--fl-line-height-sm)"}
            ]
          }
        ],
        overrides: %{
          "xs" => [
            {"--fl-progress-group-height", "0.125rem"},
            {"--fl-progress-group-dot-size", "0.375rem"},
            {"font-size", "var(--fl-font-size-xs)"},
            {"line-height", "var(--fl-line-height-xs)"}
          ],
          "sm" => [
            {"--fl-progress-group-height", "0.25rem"},
            {"--fl-progress-group-dot-size", "0.375rem"},
            {"font-size", "var(--fl-font-size-xs)"},
            {"line-height", "var(--fl-line-height-xs)"}
          ],
          "lg" => [
            {"--fl-progress-group-height", "0.75rem"},
            {"--fl-progress-group-dot-size", "0.5rem"},
            {"font-size", "var(--fl-font-size-sm)"},
            {"line-height", "var(--fl-line-height-sm)"}
          ],
          "xl" => [
            {"--fl-progress-group-height", "1rem"},
            {"--fl-progress-group-dot-size", "0.625rem"},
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
            selector:
              ~s([{marker}][data-radius="{value}"][data-progress_group] > [data-part="track"]),
            declarations: [{"border-radius", "var(--fl-radius-{value})"}]
          }
        ],
        overrides: %{"none" => [{"border-radius", "0"}]}
      )
    ]
  end
end
