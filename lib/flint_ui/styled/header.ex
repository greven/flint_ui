defmodule FlintUI.Styled.Header do
  @moduledoc false

  alias FlintUI.Styled.{Attr, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :header,
      base: FlintUI.Base.Header,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add header",
      css: "styled/header.css",
      tokens: [:color, :font, :spacing, :radius, :control, :duration, :ease],
      slots: [],
      props: [
        Prop.new(
          name: :size,
          values: ~w(sm md lg),
          default: "md",
          doc:
            "The height of the header bar. `sm` is a slim bar, `md` is the default, and `lg` gives a page title and its actions more room. The surface, border, and mobile panel are unaffected."
        ),
        Prop.new(
          name: :sticky,
          values: [true, false],
          default: true,
          doc:
            "Whether the header sticks to the top of the scroll container. Set the top offset with `--fl-header-offset` when a banner sits above it. Inside a shell, the `:header` slot is a plain wrapper, so put the sticky positioning on the slot and keep the header itself static."
        ),
        Prop.new(
          name: :surface,
          values: ~w(solid soft strong transparent),
          default: "solid",
          doc:
            "The header's background surface. `solid` is the page surface, `soft` and `strong` step up the neutral tint, and `transparent` drops the fill while keeping the bottom border. Set `outline={false}` to drop the bottom border, or `--fl-header-border: transparent` to remove every rule."
        ),
        Prop.new(
          name: :outline,
          values: [true, false],
          default: true,
          doc:
            "Draws the header's bottom border. Disable it to let the header blend into the content below; the rules above the secondary row and the mobile panel are internal dividers and stay. Set `--fl-header-border: transparent` to remove those as well."
        ),
        Prop.new(
          name: :blur,
          values: [true, false],
          default: false,
          doc:
            "Frosts the selected surface: the fill turns translucent and a backdrop blur softens the content scrolling behind it. It is most useful on the default sticky header. A transparent surface frosts the page background instead, so the bar keeps a readable tint without painting a separate card surface. When backdrop blur is unavailable or the user prefers reduced transparency, the header falls back to the opaque surface (the page background for a transparent surface)."
        ),
        Prop.new(
          name: :nav_position,
          values: ~w(start center end),
          default: "center",
          doc:
            "Where the navigation sits in the bar. `center` is the three-section layout: brand at the start, navigation in the middle, actions at the end. `start` keeps the navigation next to the brand, and `end` keeps it next to the actions."
        ),
        Prop.new(
          name: :toggle_position,
          values: ~w(start end),
          default: "end",
          doc:
            "Which side of the bar the mobile toggle sits on. `end` places it after the actions and `start` before the brand. The panel always flows under the bar."
        ),
        Prop.new(
          name: :collapse,
          values: ~w(always sm md lg xl 2xl never),
          default: "lg",
          doc:
            "The breakpoint below which the navigation collapses into the toggle panel. `always` keeps the collapsed layout at every width, and `never` keeps the navigation inline and hides the toggle."
        ),
        Prop.new(
          name: :container,
          values: [true, false],
          default: false,
          doc:
            "Caps the bar and secondary row content at `--fl-header-container-size` and centers it. The rows, the surface, the divider above the secondary row, and the bottom border stay full width, so the header can span the viewport while its content lines up with a page container. Match the page by setting `--fl-header-container-size` and `--fl-header-padding-inline` on the header."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :toggle_icon,
          type: :string,
          default: "",
          doc:
            "The icon class rendered inside the mobile toggle while the panel is closed. Set it to a class from your icon set. Empty, the default, uses the built-in hamburger mark that morphs into a close mark."
        ),
        Attr.new(
          name: :toggle_icon_open,
          type: :string,
          default: "lucide-x",
          doc:
            "The icon class rendered inside the mobile toggle while the panel is open. The default is `lucide-x`. Set it to an empty string to keep the closed icon in both states; it has no effect when `toggle_icon` is empty."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-header-surface",
          default: "var(--fl-color-surface)",
          doc:
            "The header's base background surface; `surface` selects it. `blur` paints it as a translucent mix so the page shows through."
        ),
        Var.new(
          name: "--fl-header-border",
          default: "var(--fl-color-border)",
          doc: "The header's bottom border and the rule above the secondary row."
        ),
        Var.new(
          name: "--fl-header-padding-inline",
          default: "var(--fl-spacing-lg)",
          doc: "The inline padding of the bar, the secondary row, and the mobile panel."
        ),
        Var.new(
          name: "--fl-header-container-size",
          default: "var(--fl-container-7xl)",
          doc:
            "The maximum inline size of the centered row content when `container` is set. The rows and their borders stay full width."
        ),
        Var.new(
          name: "--fl-header-offset",
          default: "0px",
          doc: "The sticky offset from the top of the scroll container."
        )
      ],
      dependencies: [:icon],
      related: [:container, :navbar]
    }
  end
end
