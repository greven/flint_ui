defmodule FlintUI.Registry.Header do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :header,
      base: FlintUI.Base.Header,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add header",
      css: "styled/header.css",
      blocks: header_blocks(),
      tokens: [:color, :font, :spacing, :radius, :control, :duration, :ease],
      slots: [],
      props: [
        Prop.new(
          name: :sticky,
          values: [true, false],
          default: true,
          doc:
            "Whether the header sticks to the top of the scroll container. Set the top offset with
            `--fl-header-offset` when a banner sits above it. Inside a shell, the `:header` slot is
            a plain wrapper, so put the sticky positioning on the slot and keep the header
            itself static. Set `measure` to let the shell track the header's rendered height."
        ),
        Prop.new(
          name: :measure,
          values: [true, false],
          default: false,
          doc:
            "Whether the header publishes its rendered height, including the secondary row and open mobile panel,
            as `--fl-header-measured-height` on the nearest shell or the document root. A `ResizeObserver` keeps
            it current; the header hook attaches even when there is no navigation. The shell prefers the
            measured height over `--fl-header-height` for its sticky offset."
        ),
        Prop.new(
          name: :surface,
          values: ~w(solid soft strong transparent),
          default: "solid",
          doc:
            "The header's background surface. `solid` is the page surface, `soft` and `strong`
            step up the neutral tint, and `transparent` drops the fill while keeping the bottom border.
            Set `outline={false}` to drop the bottom border, or `--fl-header-border:
            transparent` to remove every rule."
        ),
        Prop.new(
          name: :outline,
          values: [true, false],
          default: true,
          doc:
            "Draws the header's bottom border. Disable it to let the header blend into the content below;
            the rules above the secondary row and the mobile panel are internal dividers and stay.
            Set `--fl-header-border: transparent` to remove those as well."
        ),
        Prop.new(
          name: :blur,
          values: [true, false],
          default: false,
          doc:
            "Frosts the selected surface: the fill turns translucent and a backdrop blur
            softens the content scrolling behind it. It is most useful on the default sticky header.
            A transparent surface frosts the page background instead, so the bar keeps a readable tint without
            painting a separate card surface. When backdrop blur is unavailable or the user prefers reduced transparency,
            the header falls back to the opaque surface (the page background for a transparent surface)."
        ),
        Prop.new(
          name: :nav_position,
          values: ~w(start center end),
          default: "center",
          doc:
            "Where the navigation sits in the bar. `center` is the three-section layout: brand at the start,
            navigation in the middle, actions at the end. `start` keeps the navigation next to the brand,
            and `end` keeps it next to the actions."
        ),
        Prop.new(
          name: :toggle_position,
          values: ~w(start end),
          default: "end",
          doc:
            "Which side of the bar the mobile toggle sits on. `end` places it after the actions and `start`
            before the brand. The panel always flows under the bar."
        ),
        Prop.new(
          name: :collapse,
          values: ~w(always sm md lg xl 2xl never),
          default: "lg",
          doc:
            "The breakpoint below which the navigation collapses into the toggle panel. `always`
            keeps the collapsed layout at every width, and `never` keeps the navigation
            inline and hides the toggle."
        ),
        Prop.new(
          name: :container,
          values: [true, false],
          default: false,
          doc:
            "Caps the bar and secondary row content at the inherited `--fl-container-size`
            (falling back to `7xl`) and centers it. The rows, the surface, the divider above the secondary row,
            and the bottom border stay full width, so the header can span the viewport while its content lines
            up with a page container. Set `--fl-container-size` on a common ancestor, such as `:root`,
            to match the page; the framework's responsive `--fl-gutter` supplies the inline padding, and
            `--fl-header-container-size` and `--fl-header-padding-inline` override the header alone."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :toggle_icon,
          type: :string,
          default: "",
          doc: "The icon class rendered inside the mobile toggle while the panel is closed.
            Set it to a class from your icon set. Empty, the default, uses the built-in hamburger
            mark that morphs into a close mark."
        ),
        Attr.new(
          name: :toggle_icon_open,
          type: :string,
          default: "fl-icon-close",
          doc:
            "The icon class rendered inside the mobile toggle while the panel is open. Defaults to the `close`
            semantic alias. Set it to an empty string to keep the closed icon in both states; it has no effect
            when `toggle_icon` is empty."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-header-surface",
          default: "var(--fl-color-surface)",
          doc: "The header's base background surface; `surface` selects it. `blur` paints it
            as a translucent mix so the page shows through."
        ),
        Var.new(
          name: "--fl-header-border",
          default: "var(--fl-color-border)",
          doc: "The header's bottom border and the rule above the secondary row."
        ),
        Var.new(
          name: "--fl-header-padding-inline",
          default: "var(--fl-gutter, var(--fl-spacing-lg))",
          doc: "The inline padding of the bar, the secondary row, and the mobile panel.
            It reads the page-level `--fl-gutter` first."
        ),
        Var.new(
          name: "--fl-header-height",
          default: "3.125rem",
          doc:
            "The minimum block size of the bar; taller content grows it. The token is inherited:
            set it on the shell or a common ancestor so the bar and the shell's `--fl-shell-offset`
            agree, or on the header alone to size just this header. The header falls back
            to `3.125rem` and the shell to `0px` when it is unset."
        ),
        Var.new(
          name: "--fl-header-measured-height",
          default: "unset",
          doc:
            "The header's rendered block size, published by the opt-in `measure` prop on the nearest
            shell or the document root. The shell uses it ahead of
            `--fl-header-height` for `--fl-shell-offset`."
        ),
        Var.new(
          name: "--fl-header-container-size",
          default: "var(--fl-container-size, var(--fl-container-6xl))",
          doc: "The maximum inline size of the centered row content when `container` is set.
            It reads the page-level `--fl-container-size` first;
            the rows and their borders stay full width."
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

  # The collapse scale wraps each breakpoint's rules in its max-width media
  # condition and targets a cumulative range of values, largest breakpoint
  # first. The bar rule repeats its selector per value; the open-panel rules
  # drop their entrance animation at the `xl` step only.
  defp header_blocks do
    [
      Block.new(
        prop: :collapse,
        values: ~w(sm md lg xl 2xl),
        label: "collapse",
        reverse: true,
        media: %{
          "sm" => "max-width: 39.999rem",
          "md" => "max-width: 47.999rem",
          "lg" => "max-width: 63.999rem",
          "xl" => "max-width: 79.999rem",
          "2xl" => "max-width: 95.999rem"
        },
        rules: [
          # Only a header with a panel reserves the toggle track; without one
          # the base template keeps the actions flush with the end edge.
          %{
            selector: [
              ~s|[{marker}][data-collapse="{value}"]:has(> [data-part="bar"] > :is([data-part="nav"], [data-part="mobile"]))|,
              ~s(> [data-part="bar"])
            ],
            cumulative: true,
            declarations: [
              {"grid-template-columns", "1fr auto auto"},
              {"grid-template-areas", ~s("brand actions toggle")}
            ]
          },
          %{
            selector: [
              ~s|[{marker}][data-toggle-position="start"]:has(> [data-part="bar"] > :is([data-part="nav"], [data-part="mobile"]))|,
              ~s|:is({values_from}) > [data-part="bar"]|
            ],
            declarations: [
              {"grid-template-columns", "auto 1fr auto"},
              {"grid-template-areas", ~s("toggle brand actions")}
            ]
          },
          %{
            selector: ~s|[{marker}]:is({values_from}) > [data-part="bar"] > [data-part="toggle"]|,
            declarations: [{"display", "inline-flex"}]
          },
          %{
            selector:
              ~s|[{marker}]:is({values_from}) > [data-part="bar"] > :is([data-part="nav"], [data-part="mobile"])|,
            declarations: [
              {"grid-row", "2"},
              {"grid-column", "1 / -1"},
              {"display", "none"},
              {"animation", "fl-fade-out var(--fl-duration-base) var(--fl-ease-in-out) forwards"},
              {"transition", "display var(--fl-duration-base) allow-discrete"},
              {"align-self", "stretch"},
              {"justify-self", "stretch"},
              {"flex-direction", "column"},
              {"align-items", "stretch"},
              {"gap", "var(--fl-spacing-sm)"},
              {"max-block-size", "calc(100dvh - 4rem)"},
              {"overflow-y", "auto"},
              {"overscroll-behavior", "contain"},
              {"margin-inline", "calc(-1 * var(--fl-header-padding-inline))"},
              {"padding", "var(--fl-spacing-md) var(--fl-header-padding-inline)"},
              {"border-block-start", "1px solid var(--fl-header-border)"}
            ]
          },
          %{
            selector:
              ~s|[{marker}]:is({values_from})[data-state="open"]:not([data-mobile]) > [data-part="bar"] > [data-part="nav"]|,
            declarations: [
              {"display", "flex"},
              {"animation", "fl-fade-in var(--fl-duration-base) var(--fl-ease-out)"}
            ],
            overrides: %{"xl" => [{"animation", nil}]}
          },
          %{
            selector:
              ~s|[{marker}]:is({values_from})[data-state="open"] > [data-part="bar"] > [data-part="mobile"]|,
            declarations: [
              {"display", "flex"},
              {"animation", "fl-fade-in var(--fl-duration-base) var(--fl-ease-out)"}
            ],
            overrides: %{"xl" => [{"animation", nil}]}
          },
          %{
            selector: [
              ~s|[{marker}]:is({values_from}) > [data-part="bar"]|,
              ~s|> :is([data-part="nav"], [data-part="mobile"])|,
              ~s|[data-element="navbar"] > [data-part="list"]|
            ],
            declarations: [
              {"flex-direction", "column"},
              {"align-items", "stretch"}
            ]
          },
          %{
            selector: [
              ~s|[{marker}]:is({values_from}) > [data-part="bar"]|,
              ~s|> :is([data-part="nav"], [data-part="mobile"])|,
              ~s|:is([data-element="navbar_item"] > [data-part="content"],|,
              ~s|[data-element="navbar_menu"] > [data-part="trigger"])|
            ],
            declarations: [
              {"inline-size", "100%"},
              {"justify-content", "flex-start"}
            ]
          }
        ]
      )
    ]
  end
end
