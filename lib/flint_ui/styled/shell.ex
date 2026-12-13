defmodule FlintUI.Styled.Shell do
  @moduledoc false

  alias FlintUI.Styled.{Attr, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :shell,
      base: FlintUI.Base.Shell,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add shell",
      css: "styled/shell.css",
      tokens: [:color, :font, :spacing, :radius, :control, :duration, :ease],
      slots: [],
      props: [
        Prop.new(
          name: :layout,
          values: ~w(page app),
          default: "page",
          doc:
            "How the shell relates to the page. `page` keeps the document flow, so the page scrollbar moves everything and the rails stick under `--fl-shell-offset`; use it for docs and long-form pages, and leave the shell free to grow in block size. `app` fills the viewport (`100dvh`), keeps the header and footer in place, and lets the main region and rails scroll independently; use it for dashboards and tools, and give it a bounded height when it is embedded in normal flow. This is the usual document-flow versus viewport-frame split used by app shells."
        ),
        Prop.new(
          name: :sidebar_position,
          values: ~w(start end),
          default: "start",
          doc:
            "The side the sidebar occupies. `end` also moves the sidebar after the main content in DOM order; the aside takes the opposite side."
        ),
        Prop.new(
          name: :sidebar_size,
          values: ~w(sm md lg),
          default: "md",
          doc: "The inline size of the sidebar column: `sm`, `md`, or `lg`."
        ),
        Prop.new(
          name: :aside_size,
          values: ~w(sm md lg),
          default: "md",
          doc: "The inline size of the aside column: `sm`, `md`, or `lg`."
        ),
        Prop.new(
          name: :gap,
          values: ~w(none sm md lg),
          default: "none",
          doc: "The space between the sidebar, main content, and aside."
        ),
        Prop.new(
          name: :surface,
          values: ~w(solid soft strong transparent),
          default: "solid",
          doc:
            "The neutral surface behind the shell's content. `solid` is the page surface, `soft` and `strong` step up the neutral tint, and `transparent` lets the page show through. The sidebar and aside can override it with their own surface props."
        ),
        Prop.new(
          name: :sidebar_surface,
          values: ~w(solid transparent),
          default: "solid",
          doc:
            "The fill of the in-flow sidebar rail. `transparent` lets the shell surface show through while keeping the rail border; the off-canvas drawer keeps its own opaque surface."
        ),
        Prop.new(
          name: :aside_surface,
          values: ~w(solid soft strong transparent),
          default: "soft",
          doc:
            "The fill of the aside rail. `solid` matches the shell surface, `soft` and `strong` step up the neutral tint, and `transparent` lets the shell surface show through while keeping the rail border."
        ),
        Prop.new(
          name: :inset,
          values: [true, false],
          default: false,
          doc:
            "Moves the body — sidebar, main content, and aside — plus the footer into one bordered, rounded panel with a gutter around it. The banner and header stay outside the panel on the page background, and the panel fill follows `surface`. Use `main_inset` when only the main region should become a panel."
        ),
        Prop.new(
          name: :main_inset,
          values: [true, false],
          default: false,
          doc:
            "Wraps only the main region in a bordered, rounded panel, leaving the sidebar and aside flush. The gutter follows `--fl-shell-inset` and the border follows `--fl-shell-divider`. Ignored when the whole-body `inset` is also set."
        ),
        Prop.new(
          name: :dividers,
          values: [true, false],
          default: true,
          doc:
            "Draws the hairline separators between the sidebar, main content, aside, and footer. Disable it when adjacent surfaces already separate the regions; the off-canvas drawer keeps its own border."
        ),
        Prop.new(
          name: :outline,
          values: [true, false],
          default: true,
          doc:
            "Draws the outer border around the inset panel. Disable it to keep the rounded surface and gutter without a border; it does not affect the rail or footer dividers."
        ),
        Prop.new(
          name: :collapse,
          values: ~w(always sm md lg xl 2xl never),
          default: "lg",
          doc:
            "The breakpoint below which the sidebar becomes a drawer and the aside is hidden. `always` keeps the drawer at every width; `never` keeps the sidebar in flow and hides the toggle behavior."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :sidebar_label,
          type: :string,
          default: "Navigation",
          doc: "The accessible name of the sidebar drawer panel."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-shell-sidebar-size",
          default: "16rem",
          doc: "The inline size of the sidebar column."
        ),
        Var.new(
          name: "--fl-shell-sidebar-drawer-size",
          default: "var(--fl-shell-sidebar-size)",
          doc:
            "The inline size of the off-canvas sidebar drawer. It defaults to the rail size; set it when the rail is fluid so the mobile panel keeps a readable width."
        ),
        Var.new(
          name: "--fl-shell-aside-size",
          default: "16rem",
          doc: "The inline size of the aside column."
        ),
        Var.new(
          name: "--fl-shell-gap",
          default: "var(--fl-spacing-md)",
          doc: "The space between the shell regions."
        ),
        Var.new(
          name: "--fl-shell-padding",
          default: "var(--fl-spacing-lg)",
          doc:
            "The internal padding of the sidebar, aside, and footer. The main content has no padding of its own; match this value on the content wrapper so the regions start on the same line. Keep the shell body unpadded: the rails already pad themselves, so a gutter there applies twice and pushes the rail content out of line with the header."
        ),
        Var.new(
          name: "--fl-shell-divider",
          default: "var(--fl-color-border)",
          doc:
            "The color of the shell's region dividers, the inset panel border, and the sidebar footer rule. Set it when a layout needs a stronger or softer chrome line."
        ),
        Var.new(
          name: "--fl-shell-offset",
          default: "0px",
          doc:
            "The sticky top offset for the sidebar and aside in the `page` layout, and the scroll offset for the fixed header. When the `:header` slot is sticky, set it to the header's block size so the rails stop below it."
        ),
        Var.new(
          name: "--fl-shell-inset",
          default: "0.5rem",
          doc:
            "The gutter between the inset panel and the page edges. The body and footer share one rounded, bordered surface; the banner and header stay outside it."
        )
      ],
      related: [:header, :navlist, :container]
    }
  end
end
