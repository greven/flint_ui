defmodule FlintUI.Registry.Drawer do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :drawer,
      base: FlintUI.Base.Drawer,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add drawer",
      css: "styled/drawer.css",
      blocks: drawer_blocks(),
      tokens: [:color, :font, :spacing, :radius, :control, :duration, :ease],
      slots: [],
      props: [
        Prop.new(
          name: :side,
          values: ~w(start end top bottom),
          default: "end",
          doc: "The viewport edge the drawer is attached to."
        ),
        Prop.new(
          name: :size,
          values: ~w(xs sm md lg xl full),
          default: "md",
          doc:
            "The panel size along the axis it slides on. `full` fills the viewport axis; `xs` through `xl`
            step through the size ladder."
        ),
        Prop.new(
          name: :collapse,
          values: ~w(always sm md lg xl 2xl never),
          default: "always",
          doc:
            "The breakpoint below which the drawer overlays the page. `always` overlays at every width;
            `never` stays in flow at every width."
        ),
        Prop.new(
          name: :backdrop,
          values: ~w(dim blur none),
          default: "dim",
          doc: "The backdrop treatment. `dim` darkens the page, `blur` adds a blur filter,
            and `none` leaves it visible."
        ),
        Prop.new(
          name: :inset,
          values: [true, false],
          default: false,
          doc: "Insets the panel from the viewport edge with a gutter and rounded corners."
        ),
        Prop.new(
          name: :modal,
          values: [true, false],
          default: true,
          doc:
            "Whether an open drawer traps focus, makes the page inert, locks scroll, and shows the scrim.
            Set it to `false` for a non-blocking panel with no backdrop."
        ),
        Prop.new(
          name: :drag,
          values: ~w(none dismiss snap),
          default: "dismiss",
          doc:
            "The drag gesture. `dismiss` closes toward the attached edge; `snap` adds viewport-height
            snap points for top and bottom drawers."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :offset,
          type: :integer,
          default: 0,
          doc:
            "The extra gap in pixels between the panel and every viewport edge. `0` adds no extra gap.
            `inset` supplies a token-based gutter and rounded corners; a positive `offset`
            overrides that gutter when both are set."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-drawer-size",
          default: "20rem",
          doc: "The panel size along its sliding axis. The `size` prop sets it."
        ),
        Var.new(
          name: "--fl-drawer-padding",
          default: "var(--fl-spacing-lg)",
          doc: "The inset of the header, body, and footer regions. The panel publishes it as
            `--fl-bleed` so bleeding children such as separators span the full panel width."
        ),
        Var.new(
          name: "--fl-drawer-inset",
          default: "0px",
          doc: "The gutter between the panel and the viewport edge.
            `inset` sets it to `var(--fl-spacing-sm)`;
            `offset` sets it in pixels."
        ),
        Var.new(
          name: "--fl-drawer-surface",
          default: "var(--fl-color-surface)",
          doc: "The panel surface. The shell sets it to its sidebar surface for the in-flow rail."
        ),
        Var.new(
          name: "--fl-drawer-border",
          default: "var(--fl-color-border)",
          doc:
            "The panel border and the footer hairline. The shell sets it to `--fl-shell-divider`."
        ),
        Var.new(
          name: "--fl-drawer-backdrop",
          default: "light-dark(rgb(0 0 0 / 0.35), rgb(0 0 0 / 0.55))",
          doc: "The backdrop color behind an open drawer."
        ),
        Var.new(
          name: "--fl-drawer-transition",
          default: "var(--fl-duration-base) var(--fl-ease-in-out)",
          doc: "The timing of the slide and backdrop fade."
        )
      ],
      dependencies: [:icon],
      related: [:modal, :shell]
    }
  end

  # The drawer size scale is a literal scale; full spans the viewport.
  defp drawer_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl full),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"--fl-drawer-size", "24rem"}]
          }
        ],
        overrides: %{
          "xs" => [{"--fl-drawer-size", "16rem"}],
          "sm" => [{"--fl-drawer-size", "20rem"}],
          "lg" => [{"--fl-drawer-size", "28rem"}],
          "xl" => [{"--fl-drawer-size", "32rem"}],
          "full" => [{"--fl-drawer-size", "100%"}]
        }
      )
    ]
  end
end
