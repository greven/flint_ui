defmodule FlintUI.Base.Shell do
  @moduledoc """
  Builds the page scaffold around a header, content, and optional side regions.

  A shell owns the page's regions, not their content. Put a `FlintUI.Base.header` in
  the `:header` slot, a `FlintUI.Base.navlist` in `:sidebar`, and the primary content
  in the inner block. The shell adds a `main` landmark and a skip link; the
  header and sidebar wrappers stay plain `div`s because those components supply
  their own landmarks.

  The header region and the main region share one content column beside the
  rails, so a capped measure aligns the bar content with the page content by
  construction. To span a bar across the rails instead, render it above the
  shell and omit the `:header` slot.

      <FlintUI.Base.shell>
        <:header>
          <FlintUI.Base.header>...</FlintUI.Base.header>
        </:header>

        <:sidebar>
          <FlintUI.Base.navlist label="Main">...</FlintUI.Base.navlist>
        </:sidebar>

        <.container>...</.container>
      </FlintUI.Base.shell>

  ## Regions

  `:banner` is a full-width region above the header, useful for an announcement
  that should scroll away. It adds no padding, so put a container or an alert
  inside it.

  `:header` holds the page bar inside the content column, beside the rails
  rather than above them. `:sidebar` is the primary navigation rail, and
  `:aside` is a supplementary rail on the opposite side. With
  `sidebar_position="start"` the aside sits at the end; with `"end"` it sits at
  the start. Without a sidebar the aside sits at the end.

  `:sidebar_header` and `:sidebar_footer` are pinned regions inside the sidebar
  drawer: the header sits above the scrolling nav, and the footer stays at the
  bottom of the panel. Use them for a brand row, a workspace switcher, or a user
  menu. They only render when `:sidebar` is present, and they use the drawer's
  own header and footer parts so the nav can scroll between them.
  `:sidebar_close` supplies the drawer close control's content, normally an
  icon; without it the base fallback cross renders.

  `:aside_header` and `:aside_footer` mirror them for the aside region. The
  aside is not a drawer, so the shell wraps the `:aside` content in a scrolling
  `aside-body` part between the two pinned regions; the regions only render
  when `:aside` is present.

  `:footer` is optional and renders below the body at full width by default;
  `footer_position="column"` renders it inside the content column after main,
  between the rails like the header slot. The inner block is the main content
  and is always rendered.

  ## Page gutter

  The framework ships a responsive `--fl-gutter` (`1rem`, `1.5rem` from the
  `sm` breakpoint, and `2rem` from `lg`) that pads the main content on all four
  sides, and the footer content, header bar, and containers inline. Override it
  on `:root` or an ancestor to change it, or set it to `0px` on the shell to
  remove it. The header's
  `container` option also reads `--fl-container-size`, so one pair of variables
  on `:root` lines up the header content with a container or the page content.

  `container` on the shell caps and centers the main content within the content
  column and trims the footer content to the same `--fl-container-size`. Pair it
  with `container` on the header: the bar and the main region share the column,
  so both cap at one measure and their content aligns at every breakpoint.

  Three measures compose from these pieces. The default leaves every region
  full width, so the header bar and the main content align at the gutter. The
  bleed layout sets `container` on the shell and on the header together: both
  read `--fl-container-size` and center within the same content column, so the
  bar content and the page content cap at one measure while the surfaces stay
  full width. The restrained layout adds `inset` to panel the body or main
  region in a bordered, rounded surface.

  The `inset` option wraps either the whole body plus footer (`"body"`) or the
  main region alone (`"main"`) in a bordered, rounded panel. The surface,
  sidebar, aside, footer, and divider are exposed as `--fl-shell-*` variables,
  so a theme can restyle the scaffold without targeting its parts.

  ## Layout

  The base shell is a structural scaffold. The styled layer adds `layout`:
  `page` keeps the document flow, so the page scrollbar moves everything and
  the rails run full height beside the header and stick at the top. `app` fills
  the viewport, keeps the header and footer in place, and lets the main region
  and rails scroll independently.

  Rails chain scroll gestures into the page in `page` layout, so reaching the
  end of a rail continues into the content. In `app` layout each region
  contains its own scroll, so a rail never moves an adjacent pane. Overlay
  drawers, modals, menus, and scroll areas always contain.

  The styled layer's `sidebar_size` and `aside_size` accept the `sm`, `md`, and
  `lg` rail presets, a pixel number, an arbitrary CSS length, or a breakpoint map
  such as `%{base: "md", lg: 320}`. Each step writes the corresponding
  `--fl-shell-*-size` variable.

  ## Responsive sidebar

  The sidebar is a `FlintUI.Base.drawer` with `collapse`, so it is an in-flow rail
  above the breakpoint and an off-canvas panel below it. Point a control at the
  generated sidebar id with `data-drawer-toggle="app-shell-sidebar"`; the Drawer
  hook owns opening, focus, the backdrop, `Escape`, and returning above the
  breakpoint. Use `sidebar_label` to name the panel. Place the toggle on the same
  side as the sidebar — in the header's `:leading` slot for a `start` sidebar, its
  `:trailing` slot for an `end` sidebar.

  `collapse_mode` chooses how the sidebar behaves below the breakpoint. The
  default `overlay` slides the drawer over the content as a modal with a scrim.
  `push` keeps the sidebar in flow instead: opening it grows the sidebar grid
  column from zero to `--fl-shell-sidebar-drawer-size`, pushing the content aside
  like a drag resize does, non-modally — no scrim, no scroll lock, and `Escape`
  still closes it. The pushed rail keeps the in-flow surface and borders.
  `mini` also keeps the sidebar in flow, but as a mini rail: below the
  breakpoint the grid column narrows to `--fl-shell-sidebar-collapsed-size`
  instead of the sidebar leaving, and the root carries `data-sidebar-collapsed`
  so rail content renders its icon-only form. No drawer toggle is needed in
  this mode — the rail is always there.

  With scripting disabled, the sidebar stays in flow above the main content and
  remains reachable. The aside is supplementary and is hidden below the collapse
  breakpoint.

  ## Resizable rails

  `sidebar_resizable` and `aside_resizable` render a drag handle on the rail's
  inline edge. Dragging writes a runtime width that wins over the declarative
  size until it is reset; double-clicking the handle, pressing `Enter` on it, or
  calling `reset_shell_sidebar_size/2` restores the declarative size. A
  server-driven change to the size prop also clears the dragged width, while
  unrelated patches leave it in place. The clamp
  limits are `--fl-shell-sidebar-resize-min` and `--fl-shell-sidebar-resize-max`
  (aside: `--fl-shell-aside-resize-min` and `--fl-shell-aside-resize-max`). Set
  `on_sidebar_resize` or `on_aside_resize` to push the final pixel size to the
  server, and listen for `fl:shell:resize` to persist it anywhere else. Handles
  render only while the rail is in flow: none render with `collapse="always"`,
  and the collapse breakpoint hides them along with the rails.

  ## Mini rail

  `sidebar_collapsed` narrows the sidebar to `--fl-shell-sidebar-collapsed-size`,
  an icon-rail width. Drive it with `toggle_shell_sidebar/2`,
  `collapse_shell_sidebar/2`, and `expand_shell_sidebar/2`, or bind the attr to
  an assign to make the server the source of truth; `on_sidebar_collapse` pushes
  toggles to the server. The root carries `data-sidebar-collapsed`, so rail
  contents style their icon-only form from that hook — hiding labels is the
  content's job, not the shell's. The mini rail applies only while the sidebar
  is in flow; below the collapse breakpoint the drawer takes over.

  While the rail's column animates, the panel's header and footer keep the
  expanded layout width and the panel clips them, so the width transition
  wipes content in and out instead of reflowing it. The hook marks the
  animation with `data-sidebar-transitioning`; the scrolling body stays
  unpinned so the navlist's icon-only form centers in the true rail width.

  ## Accessibility

  The main region gets a generated id and `tabindex="-1"`, and the optional skip
  link targets it. The Drawer panel is focusable as a fallback when it contains
  no focusable content. While the drawer is open, the Drawer hook makes the
  other regions inert, keeps focus inside the sidebar, and locks scroll.

  Resize handles are focusable `separator`s with `aria-orientation="vertical"`;
  the hook maintains `aria-valuenow`, `aria-valuemin`, and `aria-valuemax` from
  the computed rail width and the clamp limits.

  The aside renders as an `aside` with `aside_label` as its accessible name.
  Pass `aside_as` when the region should not be a complementary landmark.

  ## Keyboard

  - `Tab` / `Shift+Tab` - moves through the page, and cycles inside the sidebar
    while the drawer is open.
  - `Enter` / `Space` - activates a drawer toggle or the built-in close button.
  - `Escape` - closes the drawer and returns focus to the toggle.
  - `Arrow Left` / `Arrow Right` - moves a focused resize handle inline by one step.
  - `Enter` - resets a focused resize handle to the declarative rail size.
  """

  use FlintUI.Component

  use FlintUI.Behavior,
    hook: "FlintUI.Shell",
    commands: [
      expand_sidebar: [
        doc: "Expands the sidebar from its mini rail to its full size.",
        result: "`collapsed` boolean state.",
        helper: :expand_shell_sidebar
      ],
      collapse_sidebar: [
        doc: "Collapses the sidebar to its mini rail.",
        result: "`collapsed` boolean state.",
        helper: :collapse_shell_sidebar
      ],
      toggle_sidebar: [
        doc: "Toggles the sidebar between its mini rail and full size.",
        result: "`collapsed` boolean state.",
        helper: :toggle_shell_sidebar
      ],
      reset_sidebar_size: [
        doc: "Clears a dragged sidebar width, restoring the declarative `sidebar_size`.",
        helper: :reset_shell_sidebar_size
      ],
      reset_aside_size: [
        doc: "Clears a dragged aside width, restoring the declarative `aside_size`.",
        helper: :reset_shell_aside_size
      ]
    ],
    events: [
      resize: [
        source: :client,
        doc:
          "Dispatched on the shell when a rail resize ends, whether by pointer drag or keyboard.\nBubbles up the DOM. The event `detail` is a map with `rail` (`\"sidebar\"` or `\"aside\"`) and `size` in pixels."
      ],
      sidebar_collapse: [
        name: "fl:shell:sidebar-collapse",
        source: :client,
        doc:
          "Dispatched on the shell when the mini rail toggles. Bubbles up the DOM. The event `detail`\nis a map with a `collapsed` boolean."
      ]
    ],
    server_callbacks: [
      on_sidebar_resize: [payload: [:id, :size]],
      on_aside_resize: [payload: [:id, :size]],
      on_sidebar_collapse: [payload: [:id, :collapsed]]
    ]

  @flint_schema [
    parts: [
      root: [
        %{name: "id", value: "string", doc: "Unique component DOM id, generated when omitted."},
        %{name: "[data-element]", value: "shell", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "The page scaffold."},
        %{
          name: "[data-sidebar]",
          value: "boolean",
          doc: "Present when a `:sidebar` slot is supplied."
        },
        %{
          name: "[data-sidebar-header]",
          value: "boolean",
          doc: "Present when a `:sidebar_header` slot is supplied."
        },
        %{
          name: "[data-sidebar-footer]",
          value: "boolean",
          doc: "Present when a `:sidebar_footer` slot is supplied."
        },
        %{
          name: "[data-aside]",
          value: "boolean",
          doc: "Present when an `:aside` slot is supplied."
        },
        %{
          name: "[data-aside-header]",
          value: "boolean",
          doc: "Present when an `:aside_header` slot is supplied."
        },
        %{
          name: "[data-aside-footer]",
          value: "boolean",
          doc: "Present when an `:aside_footer` slot is supplied."
        },
        %{
          name: "[data-sidebar-position]",
          value: "\"start\" | \"end\"",
          doc: "The side the sidebar occupies."
        },
        %{
          name: "[data-collapse]",
          value: "\"always\" | \"sm\" | \"md\" | \"lg\" | \"xl\" | \"2xl\" | \"never\"",
          doc: "The breakpoint below which the sidebar becomes a drawer."
        },
        %{
          name: "[data-collapse-mode]",
          value: "\"overlay\" | \"push\"",
          doc: "How the sidebar behaves below the collapse breakpoint, from `collapse_mode`."
        },
        %{
          name: "[data-footer-position]",
          value: "\"column\" | \"full\"",
          doc: "Where the footer region renders, from `footer_position`."
        },
        %{
          name: "phx-hook",
          value: "FlintUI.Shell",
          doc: "The JS hook that powers rail resizing and the mini rail."
        },
        %{
          name: "[data-sidebar-collapsed]",
          value: "boolean",
          doc: "Present when the sidebar is collapsed to its mini rail."
        },
        %{
          name: "[data-sidebar-transitioning]",
          value: "boolean",
          doc:
            "Present while the mini-rail column animates, set by the hook, so the panel's header and footer keep their expanded layout width and the transition wipes them instead of reflowing."
        },
        %{
          name: "[data-on-sidebar-resize]",
          value: "string",
          doc: "Server event pushed when a sidebar resize ends."
        },
        %{
          name: "[data-on-aside-resize]",
          value: "string",
          doc: "Server event pushed when an aside resize ends."
        },
        %{
          name: "[data-on-sidebar-collapse]",
          value: "string",
          doc: "Server event pushed when the mini rail toggles."
        },
        %{
          name: "[data-dragging]",
          value: "boolean",
          doc: "Present while a pointer drags a resize handle, set by the hook."
        }
      ],
      skip: [
        %{name: "href", value: "string", doc: "Targets the generated main id."},
        %{name: "[data-part]", value: "skip", doc: "The skip-to-content link, visible on focus."}
      ],
      banner: [
        %{name: "[data-part]", value: "banner", doc: "The full-width region above the header."}
      ],
      body: [
        %{
          name: "[data-part]",
          value: "body",
          doc: "The grid that holds the sidebar, main content, and aside."
        }
      ],
      sidebar: [
        %{
          name: "id",
          value: "string",
          doc: "Derived from the root id. `data-drawer-toggle` targets this id."
        },
        %{
          name: "[data-element]",
          value: "drawer",
          doc: "The sidebar is a `FlintUI.Base.drawer` root."
        },
        %{
          name: "[data-part]",
          value: "sidebar",
          doc:
            "The primary navigation rail. Becomes a drawer below the collapse breakpoint and stacks
            in flow when scripting is disabled."
        }
      ],
      column: [
        %{
          name: "[data-part]",
          value: "column",
          doc:
            "The content column holding the header region and the main region. It occupies the flexible grid column beside the rails, so the header and the main content share one measure."
        }
      ],
      header: [
        %{
          name: "[data-part]",
          value: "header",
          doc:
            "The header region wrapper inside the content column. A plain element; a nested `FlintUI.Base.header` supplies the banner landmark."
        }
      ],
      main: [
        %{
          name: "id",
          value: "string",
          doc: "Derived from the root id; the skip link targets it."
        },
        %{name: "[data-part]", value: "main", doc: "The primary content region."},
        %{name: "tabindex", value: "-1", doc: "Lets the skip link move focus to the region."}
      ],
      aside: [
        %{
          name: "[data-part]",
          value: "aside",
          doc:
            "The supplementary rail. Sits opposite the sidebar and is hidden below the collapse breakpoint."
        },
        %{name: "aria-label", value: "string", doc: "The accessible name from `aside_label`."}
      ],
      aside_header: [
        %{
          name: "[data-part]",
          value: "aside-header",
          doc: "The pinned region above the scrolling aside body, from the `:aside_header` slot."
        }
      ],
      aside_body: [
        %{
          name: "[data-part]",
          value: "aside-body",
          doc: "The scrolling aside content between the pinned header and footer."
        }
      ],
      aside_footer: [
        %{
          name: "[data-part]",
          value: "aside-footer",
          doc: "The pinned region below the scrolling aside body, from the `:aside_footer` slot."
        }
      ],
      footer: [
        %{
          name: "[data-part]",
          value: "footer",
          doc:
            "The optional footer region. A direct child of the root at full width, or inside the content column after main with `footer_position=\"column\"`."
        }
      ],
      sidebar_resize_handle: [
        %{name: "role", value: "separator", doc: "The window-splitter separator role."},
        %{
          name: "aria-orientation",
          value: "vertical",
          doc: "The handle separates inline-adjacent regions."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name from `sidebar_resize_label`."
        },
        %{name: "tabindex", value: "0", doc: "The handle is focusable for keyboard resizing."},
        %{
          name: "[data-part]",
          value: "sidebar-resize-handle",
          doc: "The sidebar drag handle, straddling the rail's inline edge."
        }
      ],
      aside_resize_handle: [
        %{name: "role", value: "separator", doc: "The window-splitter separator role."},
        %{
          name: "aria-orientation",
          value: "vertical",
          doc: "The handle separates inline-adjacent regions."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name from `aside_resize_label`."
        },
        %{name: "tabindex", value: "0", doc: "The handle is focusable for keyboard resizing."},
        %{
          name: "[data-part]",
          value: "aside-resize-handle",
          doc: "The aside drag handle, straddling the rail's inline edge."
        }
      ]
    ],
    states: [
      {"collapsed",
       attr: "[data-sidebar-collapsed]", doc: "The sidebar is collapsed to its mini rail."},
      {"push",
       attr: "data-collapse-mode",
       value: "push",
       doc:
         "The sidebar pushes the content below the collapse breakpoint instead of overlaying it."},
      {"mini",
       attr: "data-collapse-mode",
       value: "mini",
       doc:
         "The sidebar stays in flow as a mini rail below the collapse breakpoint instead of leaving."},
      {"open",
       selector: "[data-element=\"shell\"] [data-element=\"drawer\"][data-state=\"open\"]",
       doc: "The sidebar drawer is expanded."},
      {"closed",
       selector: "[data-element=\"shell\"] [data-element=\"drawer\"][data-state=\"closed\"]",
       doc: "The sidebar drawer is collapsed."}
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :shell,
      type: :layout,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab / Shift+Tab",
        description:
          "Moves through the page in DOM order. While the drawer is open, focus cycles inside the sidebar."
      },
      %Meta.Keyboard{
        keys: "Enter / Space",
        description: "Activates a `data-drawer-toggle` control or the built-in close button."
      },
      %Meta.Keyboard{
        keys: "Escape",
        description: "Closes the drawer and returns focus to the toggle that opened it."
      },
      %Meta.Keyboard{
        keys: "Arrow Left / Arrow Right",
        description: "Moves the focused rail resize handle inline by one step."
      },
      %Meta.Keyboard{
        keys: "Enter",
        description: "Resets the focused resize handle to the declarative rail size."
      }
    ]
  end

  @impl true
  def css_vars do
    [
      %Meta.CSSVar{
        name: "--_fl-shell-sidebar-drag-size",
        description:
          "Runtime-only sidebar width in pixels, published by the Shell hook while resizing.\nWins over the declarative size until reset."
      },
      %Meta.CSSVar{
        name: "--_fl-shell-aside-drag-size",
        description:
          "Runtime-only aside width in pixels, published by the Shell hook while resizing.\nWins over the declarative size until reset."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    id = assigns.id || FlintUI.API.use_id("fl-shell")
    sidebar? = assigns.sidebar != []
    aside? = assigns.aside != []

    aside_attrs = %{"data-part" => "aside"}

    aside_attrs =
      if assigns.aside_label not in [nil, ""] do
        Map.put(aside_attrs, "aria-label", assigns.aside_label)
      else
        aside_attrs
      end

    %{
      root:
        %{
          "id" => id,
          "phx-hook" => hook_name(),
          "data-element" => "shell",
          "data-part" => "root",
          "data-sidebar" => sidebar?,
          "data-sidebar-header" => assigns.sidebar_header != [],
          "data-sidebar-footer" => assigns.sidebar_footer != [],
          "data-aside" => aside?,
          "data-aside-header" => assigns.aside_header != [],
          "data-aside-footer" => assigns.aside_footer != [],
          "data-sidebar-position" => assigns.sidebar_position,
          "data-sidebar-collapsed" => assigns.sidebar_collapsed,
          "data-collapse" => assigns.collapse,
          "data-collapse-mode" => assigns.collapse_mode,
          "data-footer-position" => assigns.footer_position
        }
        |> Map.merge(server_callback_attrs(assigns)),
      skip: %{
        "href" => "##{id}-main",
        "data-part" => "skip"
      },
      banner: slot_class(%{"data-part" => "banner"}, assigns, :banner),
      header: slot_class(%{"data-part" => "header"}, assigns, :header),
      body: %{"data-part" => "body"},
      column: %{"data-part" => "column"},
      sidebar:
        slot_class(
          %{
            "id" => "#{id}-sidebar",
            "data-part" => "sidebar"
          },
          assigns,
          :sidebar
        ),
      main: %{
        "id" => "#{id}-main",
        "data-part" => "main",
        "tabindex" => "-1"
      },
      aside: slot_class(aside_attrs, assigns, :aside),
      aside_header: %{"data-part" => "aside-header"},
      aside_body: %{"data-part" => "aside-body"},
      aside_footer: %{"data-part" => "aside-footer"},
      footer: slot_class(%{"data-part" => "footer"}, assigns, :footer),
      sidebar_resize_handle: %{
        "role" => "separator",
        "aria-orientation" => "vertical",
        "aria-label" => assigns.sidebar_resize_label,
        "tabindex" => "0",
        "data-part" => "sidebar-resize-handle"
      },
      aside_resize_handle: %{
        "role" => "separator",
        "aria-orientation" => "vertical",
        "aria-label" => assigns.aside_resize_label,
        "tabindex" => "0",
        "data-part" => "aside-resize-handle"
      }
    }
  end

  defp slot_class(attrs, assigns, slot) do
    case Map.get(assigns, slot) do
      [entry | _] -> put_class(attrs, Map.get(entry, :class))
      _ -> attrs
    end
  end

  defp put_class(attrs, nil), do: attrs
  defp put_class(attrs, class), do: Map.put(attrs, "class", class)

  defp slot_class_value([entry | _]), do: Map.get(entry, :class)
  defp slot_class_value(_), do: nil

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :as,
        type: :string,
        default: "div",
        doc: "The root element. A plain `div` is the right default for a page scaffold."
      },
      %{
        name: :id,
        type: :string,
        default: nil,
        doc: "Unique component DOM id. Generated when omitted."
      },
      %{
        name: :main_as,
        type: :string,
        default: "main",
        doc:
          "The main region element. Keep `main` in an app; use `div` when the shell is nested inside an existing main."
      },
      %{name: :footer_as, type: :string, default: "footer", doc: "The footer region element."},
      %{
        name: :footer_position,
        type: :string,
        values: ~w(column full),
        default: "full",
        doc:
          "Where the footer region renders. `full` places it below the body, spanning the full width;\n        `column` renders it inside the content column after main, between the rails like the header slot."
      },
      %{
        name: :aside_as,
        type: :string,
        default: "aside",
        doc:
          "The aside region element. `aside` is a complementary landmark; use `div` for a purely presentational rail."
      },
      %{
        name: :aside_label,
        type: :string,
        default: "Supplemental",
        doc: "The accessible name of the aside region. Set an empty string to leave it unnamed."
      },
      %{
        name: :sidebar_label,
        type: :string,
        default: "Navigation",
        doc: "The accessible name of the sidebar drawer panel."
      },
      %{
        name: :open,
        type: :boolean,
        default: false,
        doc: "Whether the sidebar drawer is rendered open. Bind it to an assign to
          make the server the source of truth."
      },
      %{
        name: :skip,
        type: :boolean,
        default: true,
        doc: "Whether to render the skip-to-content link."
      },
      %{name: :skip_label, type: :string, default: "Skip to content", doc: "The skip link text."},
      %{
        name: :show_close,
        type: :boolean,
        default: false,
        doc:
          "Whether the sidebar drawer renders its built-in close button. Default `false`: the header\n          toggle, backdrop click, and Escape all close the drawer, so a separate close button is\n          usually redundant. Set `true` when the drawer can open without those affordances."
      },
      %{
        name: :close_label,
        type: :string,
        default: "Close navigation",
        doc:
          "The accessible name of the built-in drawer close button. Only used when `show_close` is true."
      },
      %{
        name: :sidebar_position,
        type: :string,
        values: ~w(start end),
        default: "start",
        doc:
          "The side the sidebar occupies. `end` also moves the sidebar after the main content in DOM order,
          the aside takes the opposite side."
      },
      %{
        name: :collapse,
        type: :string,
        values: ~w(always sm md lg xl 2xl never),
        default: "lg",
        doc:
          "The breakpoint below which the sidebar becomes a drawer and the aside is hidden. `always` keeps
          the drawer at every width; `never` keeps the sidebar in flow and hides the toggle behavior."
      },
      %{
        name: :collapse_mode,
        type: :string,
        values: ~w(overlay push mini),
        default: "overlay",
        doc:
          "How the sidebar behaves below the `collapse` breakpoint. `overlay` slides the drawer over the
          content as a modal with a scrim; `push` keeps the sidebar in flow and opens its grid column,
          pushing the content aside non-modally; `mini` keeps the sidebar in flow as a mini rail narrowed
          to `--fl-shell-sidebar-collapsed-size` instead of letting it leave. No effect with `collapse=\"never\"`."
      },
      %{
        name: :sidebar_resizable,
        type: :boolean,
        default: false,
        doc:
          "Whether the sidebar renders a drag handle for resizing. The clamp limits come from\n          `--fl-shell-sidebar-resize-min` and `--fl-shell-sidebar-resize-max`; double-clicking the handle\n          or pressing `Enter` on it resets to the declarative size. No handle renders when `collapse` is `\"always\"`."
      },
      %{
        name: :aside_resizable,
        type: :boolean,
        default: false,
        doc:
          "Whether the aside renders a drag handle for resizing. The clamp limits come from\n          `--fl-shell-aside-resize-min` and `--fl-shell-aside-resize-max`. No handle renders when `collapse` is `\"always\"`."
      },
      %{
        name: :sidebar_collapsed,
        type: :boolean,
        default: false,
        doc:
          "Whether the sidebar is collapsed to its mini rail, sized by `--fl-shell-sidebar-collapsed-size`.\n          Bind it to an assign to make the server the source of truth, or drive it client-side with\n          `toggle_shell_sidebar/2`. Hiding labels is the rail content's job: the root carries\n          `data-sidebar-collapsed` for contents to style from."
      },
      %{
        name: :sidebar_resize_label,
        type: :string,
        default: "Resize sidebar",
        doc: "The accessible name of the sidebar resize handle."
      },
      %{
        name: :aside_resize_label,
        type: :string,
        default: "Resize aside",
        doc: "The accessible name of the aside resize handle."
      },
      %{
        name: :on_sidebar_resize,
        type: :string,
        default: nil,
        doc:
          "The event pushed to the server when a sidebar resize ends. Receives a map with the shell's\n          `id` and the `size` in pixels."
      },
      %{
        name: :on_aside_resize,
        type: :string,
        default: nil,
        doc:
          "The event pushed to the server when an aside resize ends. Receives a map with the shell's\n          `id` and the `size` in pixels."
      },
      %{
        name: :on_sidebar_collapse,
        type: :string,
        default: nil,
        doc:
          "The event pushed to the server when the mini rail toggles. Receives a map with the shell's\n          `id` and the `collapsed` boolean."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :banner,
        doc: "A full-width region above the header, such as an announcement.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the banner wrapper."}]
      },
      %{
        name: :header,
        doc: "The header region, normally a `FlintUI.Base.header`.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the header wrapper."}]
      },
      %{
        name: :sidebar_header,
        doc: "A pinned region above the scrolling sidebar body, such as a brand row or switcher.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the sidebar header region."}
        ]
      },
      %{
        name: :sidebar,
        doc: "The primary navigation rail, normally a `FlintUI.Base.navlist`.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the sidebar wrapper."}]
      },
      %{
        name: :sidebar_footer,
        doc: "A pinned region below the scrolling sidebar body, such as a user menu.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the sidebar footer region."}
        ]
      },
      %{
        name: :sidebar_close,
        doc:
          "Content for the sidebar drawer's close control, normally an icon. The styled wrapper\n          supplies the themed close icon; without it the base fallback cross renders."
      },
      %{
        name: :aside_header,
        doc:
          "A pinned region above the scrolling aside body, such as a filter row or a title.\n          Only renders when `:aside` is present.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the aside header region."}
        ]
      },
      %{
        name: :aside,
        doc:
          "A supplementary rail opposite the sidebar. It is hidden below the collapse breakpoint.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the aside wrapper."}]
      },
      %{
        name: :aside_footer,
        doc:
          "A pinned region below the scrolling aside body, such as a summary or an action.\n          Only renders when `:aside` is present.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the aside footer region."}
        ]
      },
      %{
        name: :footer,
        doc:
          "An optional footer region. Renders below the body at full width by default, or inside the\n          content column after main between the rails with `footer_position=\"column\"`.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the footer wrapper."}]
      },
      %{name: :inner_block, required: true, doc: "The primary content."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      <a :if={@skip} {@flint_parts[:skip]}>{@skip_label}</a>

      <div :if={@banner != []} {@flint_parts[:banner]}>{render_slot(@banner)}</div>

      <div {@flint_parts[:body]}>
        <.dynamic_tag
          :if={@aside != [] and @sidebar != [] and @sidebar_position == "end"}
          tag_name={@aside_as}
          {@flint_parts[:aside]}
        >
          <div
            :if={@aside_header != []}
            {@flint_parts[:aside_header]}
            class={slot_class_value(@aside_header)}
          >
            {render_slot(@aside_header)}
          </div>
          <div {@flint_parts[:aside_body]}>{render_slot(@aside)}</div>
          <div
            :if={@aside_footer != []}
            {@flint_parts[:aside_footer]}
            class={slot_class_value(@aside_footer)}
          >
            {render_slot(@aside_footer)}
          </div>
        </.dynamic_tag>

        <div
          :if={
            @aside != [] and @sidebar != [] and @sidebar_position == "end" and @aside_resizable and
              @collapse != "always"
          }
          {@flint_parts[:aside_resize_handle]}
        >
        </div>

        <.sidebar
          :if={@sidebar != [] and @sidebar_position == "start"}
          flint_parts={@flint_parts}
          id={@id}
          side="start"
          open={@open}
          collapse={@collapse}
          collapse_mode={@collapse_mode}
          show_close={@show_close}
          close_label={@close_label}
          sidebar_label={@sidebar_label}
        >
          <:sidebar_header :if={@sidebar_header != []} class={slot_class_value(@sidebar_header)}>
            {render_slot(@sidebar_header)}
          </:sidebar_header>
          <:content>{render_slot(@sidebar)}</:content>
          <:sidebar_footer :if={@sidebar_footer != []} class={slot_class_value(@sidebar_footer)}>
            {render_slot(@sidebar_footer)}
          </:sidebar_footer>
          <:close :if={@sidebar_close != []}>{render_slot(@sidebar_close)}</:close>
        </.sidebar>

        <div
          :if={
            @sidebar != [] and @sidebar_position == "start" and @sidebar_resizable and
              @collapse != "always"
          }
          {@flint_parts[:sidebar_resize_handle]}
        >
        </div>

        <div {@flint_parts[:column]}>
          <div :if={@header != []} {@flint_parts[:header]}>{render_slot(@header)}</div>

          <.dynamic_tag tag_name={@main_as} {@flint_parts[:main]}>
            {render_slot(@inner_block)}
          </.dynamic_tag>

          <.dynamic_tag
            :if={@footer != [] and @footer_position == "column"}
            tag_name={@footer_as}
            {@flint_parts[:footer]}
          >
            {render_slot(@footer)}
          </.dynamic_tag>
        </div>

        <.dynamic_tag
          :if={@aside != [] and (@sidebar == [] or @sidebar_position == "start")}
          tag_name={@aside_as}
          {@flint_parts[:aside]}
        >
          <div
            :if={@aside_header != []}
            {@flint_parts[:aside_header]}
            class={slot_class_value(@aside_header)}
          >
            {render_slot(@aside_header)}
          </div>
          <div {@flint_parts[:aside_body]}>{render_slot(@aside)}</div>
          <div
            :if={@aside_footer != []}
            {@flint_parts[:aside_footer]}
            class={slot_class_value(@aside_footer)}
          >
            {render_slot(@aside_footer)}
          </div>
        </.dynamic_tag>

        <div
          :if={
            @aside != [] and (@sidebar == [] or @sidebar_position == "start") and
              @aside_resizable and @collapse != "always"
          }
          {@flint_parts[:aside_resize_handle]}
        >
        </div>

        <.sidebar
          :if={@sidebar != [] and @sidebar_position == "end"}
          flint_parts={@flint_parts}
          id={@id}
          side="end"
          open={@open}
          collapse={@collapse}
          collapse_mode={@collapse_mode}
          show_close={@show_close}
          close_label={@close_label}
          sidebar_label={@sidebar_label}
        >
          <:sidebar_header :if={@sidebar_header != []} class={slot_class_value(@sidebar_header)}>
            {render_slot(@sidebar_header)}
          </:sidebar_header>
          <:content>{render_slot(@sidebar)}</:content>
          <:sidebar_footer :if={@sidebar_footer != []} class={slot_class_value(@sidebar_footer)}>
            {render_slot(@sidebar_footer)}
          </:sidebar_footer>
          <:close :if={@sidebar_close != []}>{render_slot(@sidebar_close)}</:close>
        </.sidebar>

        <div
          :if={
            @sidebar != [] and @sidebar_position == "end" and @sidebar_resizable and
              @collapse != "always"
          }
          {@flint_parts[:sidebar_resize_handle]}
        >
        </div>
      </div>

      <.dynamic_tag
        :if={@footer != [] and @footer_position == "full"}
        tag_name={@footer_as}
        {@flint_parts[:footer]}
      >
        {render_slot(@footer)}
      </.dynamic_tag>
    </.dynamic_tag>
    """
  end

  schema_attrs(:sidebar,
    attrs: [
      %{name: :flint_parts, type: :map, required: true},
      %{name: :id, type: :string, required: true},
      %{name: :side, type: :string, required: true},
      %{name: :open, type: :boolean, default: false},
      %{name: :collapse, type: :string, required: true},
      %{name: :collapse_mode, type: :string, required: true},
      %{name: :show_close, type: :boolean, default: false},
      %{name: :close_label, type: :string, default: "Close navigation"},
      %{name: :sidebar_label, type: :string, required: true}
    ],
    slots: [
      %{name: :sidebar_header, attrs: [%{name: :class, type: :any}]},
      %{name: :content, required: true},
      %{name: :sidebar_footer, attrs: [%{name: :class, type: :any}]},
      %{name: :close}
    ]
  )

  defp sidebar(assigns) do
    ~H"""
    <FlintUI.Base.drawer
      {@flint_parts[:sidebar]}
      id={"#{@id}-sidebar"}
      opened={@open}
      side={@side}
      collapse={@collapse}
      modal={@collapse_mode == "overlay"}
      drag="none"
      show_close={@show_close}
      close_label={@close_label}
      aria_label={@sidebar_label}
    >
      <:header :if={@sidebar_header != []} class={slot_class_value(@sidebar_header)}>
        {render_slot(@sidebar_header)}
      </:header>
      <:close :if={@close != []}>{render_slot(@close)}</:close>
      {render_slot(@content)}
      <:footer :if={@sidebar_footer != []} class={slot_class_value(@sidebar_footer)}>
        {render_slot(@sidebar_footer)}
      </:footer>
    </FlintUI.Base.drawer>
    """
  end
end
