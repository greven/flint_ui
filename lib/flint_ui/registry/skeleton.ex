defmodule FlintUI.Registry.Skeleton do
  @moduledoc false

  alias FlintUI.Registry.{Entry, Prop, Var}

  def entry do
    %Entry{
      name: :skeleton,
      base: FlintUI.Base.Skeleton,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add skeleton",
      css: "styled/skeleton.css",
      tokens: [:color, :radius, :ease],
      related: [:loading],
      slots: [],
      props: [
        Prop.new(
          name: :pattern,
          values: ["solid", "hatched"],
          default: "solid",
          doc:
            "The fill pattern. `solid` paints the skeleton fill; `hatched` overlays fine diagonal lines
            for a static content placeholder, such as an empty panel preview. Pair it with `animation=\"none\"`
            and border utilities when the surrounding layout does not already frame the placeholder."
        ),
        Prop.new(
          name: :animation,
          values: ["pulse", "shimmer", "none"],
          default: "pulse",
          doc:
            "The loading motion: a pulsing opacity, a shimmer that sweeps across the fill, or none.
            The motion is disabled under `prefers-reduced-motion: reduce`, and `none` keeps the fill
            static for a skeleton that already sits in a reduced-motion context."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-skeleton-fill",
          default: "var(--fl-color-surface-strong)",
          doc: "The placeholder fill. Set it with `style` or a custom class to tint the skeleton;
            the shimmer highlight is derived from the same color."
        ),
        Var.new(
          name: "--fl-skeleton-line",
          default: "var(--fl-color-border)",
          doc:
            "The hatch line color used by `pattern=\"hatched\"`. It has no effect on the solid pattern."
        )
      ]
    }
  end
end
