defmodule FlintUI.Registry.Shell do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :shell,
      base: FlintUI.Base.Shell,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add shell",
      css: "styled/shell.css",
      blocks: shell_blocks(),
      tokens: [:color, :font, :spacing, :radius, :control, :duration, :ease],
      slots: [],
      props: [
        Prop.new(
          name: :layout,
          values: ~w(page app),
          default: "page",
          doc:
            "How the shell relates to the page. `page` keeps the document flow, so the page scrollbar moves everything and the
            rails run full height beside the header and stick at the top; use it for docs and long-form pages, and leave the
            shell free to grow in block size.
            `app` fills the viewport (`100dvh`), keeps the header and footer in place, and lets the main region and rails scroll
            independently; use it for dashboards and tools, and give it a bounded height when it is embedded in normal flow.
            This is the usual document-flow versus viewport-frame split used by app shells."
        ),
        Prop.new(
          name: :sidebar_position,
          values: ~w(start end),
          default: "start",
          doc: "The side the sidebar occupies. `end` also moves the sidebar after the main
            content in DOM order; the aside takes the opposite side."
        ),
        Prop.new(
          name: :sidebar_size,
          values: ~w(sm md lg),
          default: "md",
          allow_custom: true,
          type: :any,
          doc:
            "The inline size of the sidebar column. `sm`, `md`, or `lg` select the rail ladder; a number is converted from pixels to rem;
            any other CSS length or function is used as-is; or a map of breakpoint overrides such as `%{base: \"md\", lg: 20rem}` accepts
            `base`, `sm`, `md`, `lg`, `xl`, and `2xl`. The off-canvas drawer follows the base size,
            or set `--fl-shell-sidebar-drawer-size` separately."
        ),
        Prop.new(
          name: :aside_size,
          values: ~w(sm md lg),
          default: "md",
          allow_custom: true,
          type: :any,
          doc:
            "The inline size of the aside column. `sm`, `md`, or `lg` select the rail ladder; a number is converted from pixels to rem;
            any other CSS length or function is used as-is; or a map of breakpoint overrides such as `%{base: \"md\", lg: 20rem}`
            accepts `base`, `sm`, `md`, `lg`, `xl`, and `2xl`."
        ),
        Prop.new(
          name: :sidebar_resizable,
          values: [true, false],
          default: false,
          doc:
            "Whether the sidebar renders a drag handle on its inline edge. Dragging writes a runtime width\n            that wins over `sidebar_size` until reset; double-clicking the handle restores the declarative size.\n            The clamp limits are `--fl-shell-sidebar-resize-min` and `--fl-shell-sidebar-resize-max`.\n            No handle renders with `collapse=\"always\"` or below the collapse breakpoint."
        ),
        Prop.new(
          name: :aside_resizable,
          values: [true, false],
          default: false,
          doc:
            "Whether the aside renders a drag handle on its inline edge. The clamp limits are\n            `--fl-shell-aside-resize-min` and `--fl-shell-aside-resize-max`. No handle renders with\n            `collapse=\"always\"` or below the collapse breakpoint."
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
            "The neutral surface behind the shell's content, set through `--fl-shell-surface`. `solid` is the page surface,
            `soft` and `strong` step up the neutral tint, and `transparent` lets the page show through.
            The sidebar, aside, and footer can override it with their own surface props."
        ),
        Prop.new(
          name: :sidebar_surface,
          values: ~w(solid soft strong transparent),
          default: "solid",
          doc:
            "The fill of the in-flow sidebar rail, set through `--fl-shell-sidebar-surface`. `solid` matches the shell
            surface, `soft` and `strong` step up the neutral tint, and `transparent` lets the shell surface show
            through while keeping the rail border; the off-canvas drawer keeps `--fl-shell-sidebar-drawer-surface`."
        ),
        Prop.new(
          name: :aside_surface,
          values: ~w(solid soft strong transparent),
          default: "soft",
          doc:
            "The fill of the aside rail, set through `--fl-shell-aside-surface`. `solid` matches the shell surface,
            `soft` and `strong` step up the neutral tint, and `transparent` lets the shell surface
            show through while keeping the rail border."
        ),
        Prop.new(
          name: :footer_surface,
          values: ~w(solid soft strong transparent),
          default: "solid",
          doc:
            "The fill of the footer, set through `--fl-shell-footer-surface`. `solid` is the page surface,
            `soft` and `strong` step up the neutral tint, and `transparent` lets the shell surface show
            through. A `body` inset panel keeps the footer on the panel surface unless a non-solid
            footer surface is chosen."
        ),
        Prop.new(
          name: :footer_position,
          values: ~w(column full),
          default: "full",
          doc:
            "Where the footer renders. `full` spans the full width below the body; `column` renders it\n            inside the content column after main, between the rails like the header slot, so its\n            content aligns with the header and main by construction. With `column`, keep the default\n            `--fl-shell-footer-padding-inline` (the gutter) to line the footer content up with the\n            page content; `full` footers center within the shell under `container`."
        ),
        Prop.new(
          name: :inset,
          values: ~w(none body main),
          default: "none",
          doc:
            "Wraps a region in a bordered, rounded panel with a gutter around it. `body` wraps the rails, the content
            column (header and main), and the footer; `main` wraps only the main content and leaves the rails and the
            header flush. The banner stays outside the panel. The gutter follows `--fl-shell-inset`, the border follows
            `--fl-shell-divider`, and `body` uses `--fl-shell-surface` as the panel fill."
        ),
        Prop.new(
          name: :dividers,
          values: [true, false],
          default: true,
          doc:
            "Draws the hairline separators between the sidebar, main content, aside, and footer.
            Disable it when adjacent surfaces already separate the regions; the off-canvas drawer keeps its own border."
        ),
        Prop.new(
          name: :outline,
          values: [true, false],
          default: true,
          doc:
            "Draws the outer border around the `inset` panel. Disable it to keep the rounded surface and gutter
            without a border; it does not affect the rail or footer dividers."
        ),
        Prop.new(
          name: :collapse,
          values: ~w(always sm md lg xl 2xl never),
          default: "lg",
          doc:
            "The breakpoint below which the sidebar becomes a drawer and the aside is hidden. `always`
            keeps the drawer at every width; `never` keeps the sidebar in flow and hides the toggle behavior."
        ),
        Prop.new(
          name: :collapse_mode,
          values: ~w(overlay push mini),
          default: "overlay",
          doc:
            "How the sidebar behaves below the `collapse` breakpoint. `overlay` slides the drawer over the
            content as a modal with a scrim; `push` keeps the sidebar in flow and opens its grid column from
            zero to `--fl-shell-sidebar-drawer-size`, pushing the content aside non-modally (no scrim, no
            scroll lock, `Escape` still closes). The pushed rail keeps the in-flow surface and borders.
            `mini` keeps the sidebar in flow as a mini rail narrowed to `--fl-shell-sidebar-collapsed-size`
            instead of letting it leave; the root carries `data-sidebar-collapsed` below the breakpoint so
            rail content renders its icon-only form. No effect with `collapse=\"never\"`."
        ),
        Prop.new(
          name: :sidebar_collapsed,
          values: [true, false],
          default: false,
          doc:
            "Whether the sidebar is collapsed to its mini rail, sized by `--fl-shell-sidebar-collapsed-size`.\n            Drive it with the `toggle_shell_sidebar/2` command helpers or bind it to an assign; the root\n            carries `data-sidebar-collapsed` so rail contents can render their icon-only form. Applies only\n            while the sidebar is in flow."
        ),
        Prop.new(
          name: :container,
          values: [true, false],
          default: false,
          doc:
            "Caps and centers the main content within the content column at the inherited `--fl-container-size` (falling
            back to `6xl`) and trims the footer content to the same measure while its surface stays full width. Pair it
            with `container` on `FlintUI.Base.header`: the bar and main share the content column, so both cap at one
            measure and their content aligns at every breakpoint. The framework's responsive `--fl-gutter` aligns the
            regions, and overriding it on the shell or `:root` changes both."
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
          doc:
            "The base inline size of the sidebar column. The `sidebar_size` prop sets it from a preset or an arbitrary CSS value."
        ),
        Var.new(
          name: "--fl-shell-sidebar-size-sm",
          default: "var(--fl-shell-sidebar-size)",
          doc: "The sidebar size from the `sm` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-sidebar-size-md",
          default: "var(--fl-shell-sidebar-size-sm)",
          doc: "The sidebar size from the `md` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-sidebar-size-lg",
          default: "var(--fl-shell-sidebar-size-md)",
          doc: "The sidebar size from the `lg` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-sidebar-size-xl",
          default: "var(--fl-shell-sidebar-size-lg)",
          doc: "The sidebar size from the `xl` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-sidebar-size-2xl",
          default: "var(--fl-shell-sidebar-size-xl)",
          doc: "The sidebar size from the `2xl` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-sidebar-drawer-size",
          default: "var(--fl-shell-sidebar-size)",
          doc:
            "The inline size of the off-canvas sidebar drawer. It defaults to the base rail size;
            set it when the rail is fluid or responsive so the mobile panel keeps a readable width."
        ),
        Var.new(
          name: "--fl-shell-aside-size",
          default: "16rem",
          doc:
            "The base inline size of the aside column. The `aside_size` prop sets it from a preset or
            an arbitrary CSS value."
        ),
        Var.new(
          name: "--fl-shell-aside-size-sm",
          default: "var(--fl-shell-aside-size)",
          doc: "The aside size from the `sm` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-aside-size-md",
          default: "var(--fl-shell-aside-size-sm)",
          doc: "The aside size from the `md` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-aside-size-lg",
          default: "var(--fl-shell-aside-size-md)",
          doc: "The aside size from the `lg` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-aside-size-xl",
          default: "var(--fl-shell-aside-size-lg)",
          doc: "The aside size from the `xl` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-aside-size-2xl",
          default: "var(--fl-shell-aside-size-xl)",
          doc: "The aside size from the `2xl` breakpoint."
        ),
        Var.new(
          name: "--fl-shell-sidebar-resize-min",
          default: "12rem",
          doc:
            "The smallest width the sidebar resize handle drags to. The Shell hook clamps the dragged\n            width between this and `--fl-shell-sidebar-resize-max`."
        ),
        Var.new(
          name: "--fl-shell-sidebar-resize-max",
          default: "24rem",
          doc: "The largest width the sidebar resize handle drags to."
        ),
        Var.new(
          name: "--fl-shell-sidebar-collapsed-size",
          default: "4.5rem",
          doc:
            "The inline size of the sidebar column while `sidebar_collapsed` is set — the mini rail width.\n            Rail contents render their icon-only form from the root's `data-sidebar-collapsed` hook."
        ),
        Var.new(
          name: "--fl-shell-aside-resize-min",
          default: "12rem",
          doc: "The smallest width the aside resize handle drags to."
        ),
        Var.new(
          name: "--fl-shell-aside-resize-max",
          default: "24rem",
          doc: "The largest width the aside resize handle drags to."
        ),
        Var.new(
          name: "--fl-shell-gap",
          default: "var(--fl-spacing-md)",
          doc: "The space between the shell regions."
        ),
        Var.new(
          name: "--fl-shell-padding",
          default: "var(--fl-spacing-lg)",
          doc: "The internal padding of the sidebar and aside, and the fallback inline padding
            of the footer. The footer reads the page-level `--fl-gutter` first. Keep the shell
            body unpadded: the rails already pad themselves, so a gutter there applies twice
            and pushes the rail content out of line with the header."
        ),
        Var.new(
          name: "--fl-shell-main-padding-inline",
          default: "var(--fl-gutter, 0px)",
          doc:
            "The inline padding of the main content. It reads the framework's responsive `--fl-gutter`
            first, which aligns the main content with the header; overriding `--fl-gutter`
            on `:root` or an ancestor changes both. Set `--fl-shell-main-padding-inline`
            on the shell to override the gutter for the main region alone."
        ),
        Var.new(
          name: "--fl-shell-main-padding-block",
          default: "var(--fl-gutter, 0px)",
          doc: "The block padding of the main content, so the content region is padded on all
            four sides and raw content in main is inset too. It reads the same responsive
            `--fl-gutter` as the inline padding, keeping all sides consistent at every
            breakpoint. A direct `page_content` region defers its own block padding to
            main; set this to `0px` to take the block padding back from main."
        ),
        Var.new(
          name: "--fl-shell-footer-padding-inline",
          default: "var(--fl-gutter, var(--fl-shell-padding))",
          doc:
            "The inline padding of the footer content. It reads the framework's responsive `--fl-gutter` first
            and falls back to `--fl-shell-padding`; set it on the shell to override the gutter
            for the footer alone. With `footer_position=\"column\"` the footer renders inside the
            content column, so the default gutter lines its content up with the header and main;
            a `full` footer spans the shell width and centers its content under `container`."
        ),
        Var.new(
          name: "--fl-shell-container-size",
          default: "var(--fl-container-size, var(--fl-container-6xl))",
          doc:
            "The maximum inline size of the main content and footer content when `container` is set.
            It reads the page-level `--fl-container-size` first; the footer surface and the rails
            keep their full width, and the header shares the content column."
        ),
        Var.new(
          name: "--fl-shell-surface",
          default: "var(--fl-color-surface)",
          doc:
            "The shell surface and the fill of a `body` inset panel. The `surface` prop sets it."
        ),
        Var.new(
          name: "--fl-shell-sidebar-surface",
          default: "var(--fl-color-surface)",
          doc:
            "The fill of the in-flow sidebar rail. The `sidebar_surface` prop sets it; the off-canvas drawer uses
            `--fl-shell-sidebar-drawer-surface` instead."
        ),
        Var.new(
          name: "--fl-shell-sidebar-drawer-surface",
          default: "var(--fl-color-surface)",
          doc:
            "The fill of the off-canvas sidebar drawer. It stays opaque when the in-flow rail is transparent."
        ),
        Var.new(
          name: "--fl-shell-aside-surface",
          default: "var(--fl-color-surface-subtle)",
          doc: "The fill of the aside rail. The `aside_surface` prop sets it."
        ),
        Var.new(
          name: "--fl-shell-footer-surface",
          default: "var(--fl-color-surface)",
          doc:
            "The fill of the footer. The `footer_surface` prop sets it. A `body` inset panel makes it
            follow `--fl-shell-surface` so the panel and footer share one surface, unless a non-solid
            footer surface is chosen."
        ),
        Var.new(
          name: "--fl-shell-divider",
          default: "var(--fl-color-border)",
          doc:
            "The color of the shell's region dividers, the inset panel border, and the sidebar footer rule.
            Set it when a layout needs a stronger or softer chrome line."
        ),
        Var.new(
          name: "--fl-shell-offset",
          default: "0px",
          doc:
            "The sticky top offset for the rails in the `page` layout. The rails run full height beside
            the header in the content column, so the default is `0px`; set it when fixed chrome outside
            the shell should clear the rails."
        ),
        Var.new(
          name: "--fl-shell-inset",
          default: "0.5rem",
          doc:
            "The gutter between the `inset` panel and the page edges. A `body` inset shares
            one rounded, bordered surface between the body and footer; a `main` inset panels the
            main region alone. The banner stays outside either panel; the header sits in the content
            column, so a `body` inset panels it too."
        )
      ],
      related: [:header, :navlist, :container]
    }
  end

  # The gap scale; `none` maps to a literal zero.
  # The gap scale, the responsive column ladder steps the sidebar and aside columns at each
  # breakpoint. The collapse scales wrap each breakpoint's rules in its media
  # condition; the max-width scale targets a cumulative range of values and
  # lists the largest breakpoint first, so it renders in reverse.
  defp shell_blocks do
    [
      Block.gap_scale("--fl-shell-gap", ~w(none sm md lg), zero_value: "none", zero: "0px"),
      Block.new(
        prop: :breakpoint,
        values: ~w(sm md lg xl 2xl),
        label: "columns",
        media: %{
          "sm" => "min-width: 40rem",
          "md" => "min-width: 48rem",
          "lg" => "min-width: 64rem",
          "xl" => "min-width: 80rem",
          "2xl" => "min-width: 96rem"
        },
        rules: [
          %{
            selector: ~s([{marker}]),
            declarations: [
              {"--_fl-shell-sidebar-expanded",
               "var(--_fl-shell-sidebar-drag-size, var(--fl-shell-sidebar-size-{value}))"},
              {"--_fl-shell-sidebar-column", "var(--_fl-shell-sidebar-expanded)"},
              {"--_fl-shell-aside-column",
               "var(--_fl-shell-aside-drag-size, var(--fl-shell-aside-size-{value}))"}
            ]
          }
        ]
      ),
      Block.new(
        prop: :collapse,
        values: ~w(sm md lg xl 2xl),
        label: "collapse_min",
        media: %{
          "sm" => "min-width: 40rem",
          "md" => "min-width: 48rem",
          "lg" => "min-width: 64rem",
          "xl" => "min-width: 80rem",
          "2xl" => "min-width: 96rem"
        },
        rules: [
          %{
            selector:
              ~s|[{marker}][data-collapse="{value}"][data-layout="page"] > [data-part="body"] > [data-part="sidebar"] > [data-part="panel"]|,
            declarations: [
              {"position", "sticky"},
              {"inset-block-start", "var(--fl-shell-offset)"},
              {"min-block-size", "calc(100dvh - var(--fl-shell-offset))"},
              {"max-block-size", "calc(100dvh - var(--fl-shell-offset))"},
              {"overflow-y", "auto"}
            ]
          },
          %{
            selector:
              ~s([{marker}][data-collapse="{value}"] > [data-part="body"] > [data-part="sidebar"]),
            declarations: [{"--fl-drawer-surface", "var(--fl-shell-sidebar-surface)"}]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse="{value}"]:not([data-dividers]) > [data-part="body"] > [data-part="sidebar"] > [data-part="panel"]|,
            declarations: [{"border-inline", "0"}]
          }
        ]
      ),
      Block.new(
        prop: :collapse,
        values: ~w(sm md lg xl 2xl),
        label: "collapse_max",
        reverse: true,
        media: %{
          "sm" => "max-width: 39.999rem",
          "md" => "max-width: 47.999rem",
          "lg" => "max-width: 63.999rem",
          "xl" => "max-width: 79.999rem",
          "2xl" => "max-width: 95.999rem"
        },
        rules: [
          %{
            selector: ~s|[{marker}]:is({values_from})|,
            declarations: [{"--fl-shell-offset", "0px"}]
          },
          # Overlay mode collapses the body to one column below the breakpoint;
          # push mode keeps the rail column and drives it from the drawer state;
          # mini mode keeps the rail column at the collapsed size.
          %{
            selector:
              ~s|[{marker}]:is({values_from}):not([data-collapse-mode="push"]):not([data-collapse-mode="mini"]) > [data-part="body"]|,
            declarations: [{"grid-template-columns", "minmax(0, 1fr)"}]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"]:not([data-sidebar]):is({values_from}) > [data-part="body"]|,
            declarations: [{"grid-template-columns", "minmax(0, 1fr)"}]
          },
          %{
            selector: ~s|[{marker}]:is({values_from}) > [data-part="body"] > [data-part="aside"]|,
            declarations: [{"display", "none"}]
          },
          %{
            selector:
              ~s|[{marker}][data-layout="app"]:is({values_from}):not([data-collapse-mode="push"]):not([data-collapse-mode="mini"]) > [data-part="body"]|,
            declarations: [{"overflow-y", "auto"}]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"]:not([data-sidebar])[data-layout="app"]:is({values_from}) > [data-part="body"]|,
            declarations: [{"overflow-y", "auto"}]
          },
          %{
            selector:
              ~s|[{marker}][data-layout="app"]:is({values_from}):not([data-collapse-mode="push"]):not([data-collapse-mode="mini"]) > [data-part="body"] > [data-part="column"] > [data-part="main"]|,
            declarations: [{"overflow", "visible"}]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"]:not([data-sidebar])[data-layout="app"]:is({values_from}) > [data-part="body"] > [data-part="column"] > [data-part="main"]|,
            declarations: [{"overflow", "visible"}]
          },
          %{
            selector:
              ~s|[{marker}]:is({values_from}) > [data-part="body"] > [data-part="sidebar-resize-handle"], [{marker}]:is({values_from}) > [data-part="body"] > [data-part="aside-resize-handle"]|,
            declarations: [{"display", "none"}]
          },
          # Push mode: the sidebar column opens from zero to the drawer size,
          # pushing the content aside; the gap rides along so the closed shell
          # keeps no leading strip.
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"][data-sidebar]:is({values_from}) > [data-part="body"]|,
            declarations: [
              {"--_fl-shell-sidebar-column", "0px"},
              {"column-gap", "0px"},
              {"transition",
               "grid-template-columns var(--fl-duration-base) var(--fl-ease-in-out), column-gap var(--fl-duration-base) var(--fl-ease-in-out)"}
            ]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"][data-sidebar]:is({values_from}) > [data-part="body"]:has(> [data-part="sidebar"][data-state="open"])|,
            declarations: [
              {"--_fl-shell-sidebar-column", "var(--fl-shell-sidebar-drawer-size)"},
              {"column-gap", "var(--fl-shell-gap)"}
            ]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"][data-sidebar][data-sidebar-position="start"]:is({values_from}) > [data-part="body"]|,
            declarations: [
              {"grid-template-columns", "var(--_fl-shell-sidebar-column) minmax(0, 1fr)"}
            ]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"][data-sidebar][data-sidebar-position="end"]:is({values_from}) > [data-part="body"]|,
            declarations: [
              {"grid-template-columns", "minmax(0, 1fr) var(--_fl-shell-sidebar-column)"}
            ]
          },
          # The drawer stays in flow as the rail column and clips its sliding
          # panel; the panel keeps the overlay slide transform.
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"][data-sidebar]:is({values_from}) > [data-part="body"] > [data-part="sidebar"]|,
            declarations: [
              {"position", "sticky"},
              {"inset", "auto"},
              {"inset-block-start", "0px"},
              {"z-index", "auto"},
              {"overflow", "hidden"},
              {"--fl-drawer-surface", "var(--fl-shell-sidebar-surface)"}
            ]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"][data-sidebar][data-layout="page"]:is({values_from}) > [data-part="body"] > [data-part="sidebar"]|,
            declarations: [
              {"align-self", "start"},
              {"block-size", "100dvh"},
              {"max-block-size", "100dvh"}
            ]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"][data-sidebar][data-layout="app"]:is({values_from}) > [data-part="body"] > [data-part="sidebar"]|,
            declarations: [
              {"position", "relative"},
              {"align-self", "stretch"},
              {"block-size", "auto"},
              {"max-block-size", "none"}
            ]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="push"][data-sidebar]:is({values_from}) > [data-part="body"] > [data-part="sidebar"] > [data-part="panel"]|,
            declarations: [
              {"max-inline-size", "none"},
              {"box-shadow", "none"}
            ]
          },
          # Mini mode: the sidebar never leaves — below the breakpoint the
          # drawer stays in flow as a mini rail. The column width follows the
          # root's `data-sidebar-collapsed` hook (set by the Shell hook below
          # the breakpoint), so a manual toggle can widen the rail. The rules
          # mirror the in-flow rail above the breakpoint: the root and panel
          # lose their off-canvas positioning, the drawer chrome hides, and
          # the page layout keeps the sticky full-height panel.
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="mini"][data-sidebar]:is({values_from}) > [data-part="body"] > [data-part="sidebar"]|,
            declarations: [
              {"position", "relative"},
              {"inset", "auto"},
              {"z-index", "auto"},
              {"visibility", "visible"},
              {"pointer-events", "auto"},
              {"--fl-drawer-surface", "var(--fl-shell-sidebar-surface)"}
            ]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="mini"][data-sidebar]:is({values_from}) > [data-part="body"] > [data-part="sidebar"] > [data-part="backdrop"], [{marker}][data-collapse-mode="mini"][data-sidebar]:is({values_from}) > [data-part="body"] > [data-part="sidebar"] > [data-part="panel"] > [data-part="handle"], [{marker}][data-collapse-mode="mini"][data-sidebar]:is({values_from}) > [data-part="body"] > [data-part="sidebar"] > [data-part="panel"] > [data-part="close"]|,
            declarations: [{"display", "none"}]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="mini"][data-sidebar]:is({values_from}) > [data-part="body"] > [data-part="sidebar"] > [data-part="panel"]|,
            declarations: [
              {"position", "relative"},
              {"inset", "auto"},
              {"inline-size", "auto"},
              {"max-inline-size", "none"},
              {"block-size", "auto"},
              {"max-block-size", "none"},
              {"border-radius", "0"},
              {"box-shadow", "none"},
              {"transform", "none"},
              {"transition", "none"}
            ]
          },
          %{
            selector:
              ~s|[{marker}][data-collapse-mode="mini"][data-sidebar][data-layout="page"]:is({values_from}) > [data-part="body"] > [data-part="sidebar"] > [data-part="panel"]|,
            declarations: [
              {"position", "sticky"},
              {"inset-block-start", "var(--fl-shell-offset)"},
              {"min-block-size", "calc(100dvh - var(--fl-shell-offset))"},
              {"max-block-size", "calc(100dvh - var(--fl-shell-offset))"},
              {"overflow-y", "auto"}
            ]
          }
        ]
      )
    ]
  end
end
