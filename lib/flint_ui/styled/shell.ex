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
            "How the shell fills its container. `page` follows the document flow; `app` fills the viewport and keeps the header and footer in place while the middle regions scroll independently."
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
          default: "md",
          doc: "The space between the sidebar, main content, and aside."
        ),
        Prop.new(
          name: :inset,
          values: [true, false],
          default: false,
          doc:
            "Wraps the sidebar, main content, and aside in one bordered, rounded panel, and keeps the whole scaffold off the page edges."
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
          doc: "The internal padding of the sidebar, aside, and footer."
        ),
        Var.new(
          name: "--fl-shell-offset",
          default: "0px",
          doc:
            "The sticky top offset for the sidebar and aside in the `page` layout, and the scroll offset for the fixed header."
        ),
        Var.new(
          name: "--fl-shell-inset",
          default: "0.25rem",
          doc: "The gap between the shell and the page edges when `inset` is on."
        )
      ],
      related: [:header, :navlist, :container]
    }
  end
end
