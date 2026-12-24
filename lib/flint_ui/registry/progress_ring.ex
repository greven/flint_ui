defmodule FlintUI.Registry.ProgressRing do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :progress_ring,
      base: FlintUI.Base.ProgressRing,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add progress_ring",
      css: "styled/progress_ring.css",
      blocks: progress_ring_blocks(),
      tokens: [:color, :font, :spacing, :duration, :ease],
      related: [{:progress, nav: false}],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          allow_custom: true,
          type: :any,
          doc:
            "The outer diameter of the ring and the size of the status text. `xs` is 2.5rem, `sm` 3rem, `md` 4rem,
            `lg` 6rem, and `xl` 8rem, or a number of pixels converted to rem (`40` becomes `2.5rem`)."
        ),
        Prop.new(
          name: :thickness,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc:
            "The stroke width as a share of the diameter, so the ring stays proportional at every `size`.
            `xs` is 3%, `sm` 4%, `md` 6%, `lg` 8%, and `xl` 10%."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "primary",
          allow_custom: true,
          doc:
            "The arc color, a palette hue such as `pink` or `cyan`, or a raw CSS color such as `#1D72FE`
            for a one-off accent. The track stays neutral."
        ),
        Prop.new(
          name: :indeterminate,
          values: ["spin", "sweep"],
          default: "spin",
          doc: "The motion used while the ring is indeterminate: a fixed arc that rotates,
            or an arc that grows and shrinks while it rotates. Ignored when `value` is set;
            whether the ring is indeterminate is decided by omitting `value`."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-progress-ring-color",
          default: "var(--fl-color-primary)",
          doc: "The filled arc."
        ),
        Var.new(
          name: "--fl-progress-ring-track",
          default: "var(--fl-color-surface-strong)",
          doc: "The unfilled circle behind the arc."
        ),
        Var.new(
          name: "--fl-progress-ring-size",
          default: "4rem",
          doc:
            "The outer diameter of the ring, which the `size` prop sets. Override it for a one-off diameter."
        ),
        Var.new(
          name: "--fl-progress-ring-thickness",
          default: "6",
          doc:
            "The stroke width in the ring's 100-unit drawing space, which the `thickness` prop sets.
            The value is unitless and scales with the diameter."
        )
      ],
      color_vars: [
        fill: "--fl-progress-ring-color"
      ]
    }
  end

  # The size scale pairs a literal diameter with stepped font tokens; the
  # thickness scale is a literal share of the drawing space.
  defp progress_ring_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        label: "size",
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"][data-progress_ring]),
            declarations: [
              {"--fl-progress-ring-size", "4rem"},
              {"font-size", "var(--fl-font-size-{value})"},
              {"line-height", "var(--fl-line-height-{value})"}
            ]
          }
        ],
        overrides: %{
          "xs" => [{"--fl-progress-ring-size", "2.5rem"}],
          "sm" => [
            {"--fl-progress-ring-size", "3rem"},
            {"font-size", "var(--fl-font-size-xs)"},
            {"line-height", "var(--fl-line-height-xs)"}
          ],
          "lg" => [
            {"--fl-progress-ring-size", "6rem"},
            {"font-size", "var(--fl-font-size-md)"},
            {"line-height", "var(--fl-line-height-md)"}
          ],
          "md" => [
            {"font-size", "var(--fl-font-size-sm)"},
            {"line-height", "var(--fl-line-height-sm)"}
          ],
          "xl" => [{"--fl-progress-ring-size", "8rem"}]
        }
      ),
      Block.new(
        prop: :thickness,
        values: ~w(xs sm md lg xl),
        label: "thickness",
        rules: [
          %{
            selector: ~s([{marker}][data-thickness="{value}"][data-progress_ring]),
            declarations: [{"--fl-progress-ring-thickness", "6"}]
          }
        ],
        overrides: %{
          "xs" => [{"--fl-progress-ring-thickness", "3"}],
          "sm" => [{"--fl-progress-ring-thickness", "4"}],
          "lg" => [{"--fl-progress-ring-thickness", "8"}],
          "xl" => [{"--fl-progress-ring-thickness", "10"}]
        }
      )
    ]
  end
end
