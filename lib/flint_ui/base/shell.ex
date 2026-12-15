defmodule FlintUI.Base.Shell do
  @moduledoc """
  Builds the page scaffold around a header, content, and optional side regions.

  A shell owns the page's regions, not their content. Put a `FlintUI.header` in
  the `:header` slot, a `FlintUI.navlist` in `:sidebar`, and the primary content
  in the inner block. The shell adds a `main` landmark and a skip link; the
  header and sidebar wrappers stay plain `div`s because those components supply
  their own landmarks.

      <FlintUI.shell>
        <:header>
          <FlintUI.header>...</FlintUI.header>
        </:header>

        <:sidebar>
          <FlintUI.navlist label="Main">...</FlintUI.navlist>
        </:sidebar>

        <.container>...</.container>
      </FlintUI.shell>

  ## Regions

  `:banner` is a full-width region above the header, useful for an announcement
  that should scroll away. It adds no padding, so put a container or an alert
  inside it.

  `:header` holds the page bar. `:sidebar` is the primary navigation rail, and
  `:aside` is a supplementary rail on the opposite side. With
  `sidebar_position="start"` the aside sits at the end; with `"end"` it sits at
  the start. Without a sidebar the aside sits at the end.

  `:sidebar_header` and `:sidebar_footer` are pinned regions inside the sidebar
  drawer: the header sits above the scrolling nav, and the footer stays at the
  bottom of the panel. Use them for a brand row, a workspace switcher, or a user
  menu. They only render when `:sidebar` is present, and they use the drawer's
  own header and footer parts so the nav can scroll between them.

  `:footer` is optional. The inner block is the main content and is always
  rendered.

  ## Page gutter

  The framework ships a responsive `--fl-gutter` (`1rem`, `1.5rem` from the
  `sm` breakpoint, and `2rem` from `lg`) that pads the main content, footer
  content, header bar, and containers. Override it on `:root` or an ancestor to
  change it, or set it to `0px` on the shell to remove it. The header's
  `container` option also reads `--fl-container-size`, so one pair of variables
  on `:root` lines up the header content with a container or the page content.

  `container` on the shell caps and centers the main content and trims the
  footer content to the same `--fl-container-size` while the header, footer
  surface, sidebar, and aside stay full width. Pair it with `container` on the
  header so the bar content and main content share one measure.

  The `inset` option wraps either the whole body plus footer (`"body"`) or the
  main region alone (`"main"`) in a bordered, rounded panel. The surface,
  sidebar, aside, footer, and divider are exposed as `--fl-shell-*` variables,
  so a theme can restyle the scaffold without targeting its parts.

  ## Layout

  The base shell is a structural scaffold. The styled layer adds `layout`:
  `page` keeps the document flow, so the page scrollbar moves everything and
  the rails stick under the configured offset. `app` fills the viewport, keeps
  the header and footer in place, and lets the main region and rails scroll
  independently.

  Rails chain scroll gestures into the page in `page` layout, so reaching the
  end of a rail continues into the content. In `app` layout each region
  contains its own scroll, so a rail never moves an adjacent pane. Overlay
  drawers, modals, menus, and scroll areas always contain.

  The styled layer's `sidebar_size` and `aside_size` accept the `sm`, `md`, and
  `lg` rail presets, a pixel number, an arbitrary CSS length, or a breakpoint map
  such as `%{base: "md", lg: 320}`. Each step writes the corresponding
  `--fl-shell-*-size` variable.

  ## Responsive sidebar

  The sidebar is a `FlintUI.drawer` with `collapse`, so it is an in-flow rail
  above the breakpoint and an off-canvas panel below it. Point a control at the
  generated sidebar id with `data-drawer-toggle="app-shell-sidebar"`; the Drawer
  hook owns opening, focus, the backdrop, `Escape`, and returning above the
  breakpoint. Use `sidebar_label` to name the panel.

  With scripting disabled, the sidebar stays in flow above the main content and
  remains reachable. The aside is supplementary and is hidden below the collapse
  breakpoint.

  ## Accessibility

  The main region gets a generated id and `tabindex="-1"`, and the optional skip
  link targets it. The Drawer panel is focusable as a fallback when it contains
  no focusable content. While the drawer is open, the Drawer hook makes the
  other regions inert, keeps focus inside the sidebar, and locks scroll.

  The aside renders as an `aside` with `aside_label` as its accessible name.
  Pass `aside_as` when the region should not be a complementary landmark.

  ## Keyboard

  - `Tab` / `Shift+Tab` - moves through the page, and cycles inside the sidebar
    while the drawer is open.
  - `Enter` / `Space` - activates a drawer toggle or the built-in close button.
  - `Escape` - closes the drawer and returns focus to the toggle.
  """

  use FlintUI.Component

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
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "Unique component DOM id, generated when omitted."
        },
        %Meta.PartAttr{
          name: "[data-element]",
          value: "shell",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "The page scaffold."
        },
        %Meta.PartAttr{
          name: "[data-sidebar]",
          value: "boolean",
          description: "Present when a `:sidebar` slot is supplied."
        },
        %Meta.PartAttr{
          name: "[data-sidebar-header]",
          value: "boolean",
          description: "Present when a `:sidebar_header` slot is supplied."
        },
        %Meta.PartAttr{
          name: "[data-sidebar-footer]",
          value: "boolean",
          description: "Present when a `:sidebar_footer` slot is supplied."
        },
        %Meta.PartAttr{
          name: "[data-aside]",
          value: "boolean",
          description: "Present when an `:aside` slot is supplied."
        },
        %Meta.PartAttr{
          name: "[data-sidebar-position]",
          value: ~s("start" | "end"),
          description: "The side the sidebar occupies."
        },
        %Meta.PartAttr{
          name: "[data-collapse]",
          value: ~s("always" | "sm" | "md" | "lg" | "xl" | "2xl" | "never"),
          description: "The breakpoint below which the sidebar becomes a drawer."
        }
      ],
      skip: [
        %Meta.PartAttr{
          name: "href",
          value: "string",
          description: "Targets the generated main id."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "skip",
          description: "The skip-to-content link, visible on focus."
        }
      ],
      banner: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "banner",
          description: "The full-width region above the header."
        }
      ],
      header: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "header",
          description:
            "The header region wrapper. A plain element; a nested `FlintUI.header` supplies the banner landmark."
        }
      ],
      body: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "body",
          description: "The grid that holds the sidebar, main content, and aside."
        }
      ],
      sidebar: [
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "Derived from the root id. `data-drawer-toggle` targets this id."
        },
        %Meta.PartAttr{
          name: "[data-element]",
          value: "drawer",
          description: "The sidebar is a `FlintUI.drawer` root."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "sidebar",
          description:
            "The primary navigation rail. Becomes a drawer below the collapse breakpoint and stacks in flow when scripting is disabled."
        }
      ],
      main: [
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "Derived from the root id; the skip link targets it."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "main",
          description: "The primary content region."
        },
        %Meta.PartAttr{
          name: "tabindex",
          value: "-1",
          description: "Lets the skip link move focus to the region."
        }
      ],
      aside: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "aside",
          description:
            "The supplementary rail. Sits opposite the sidebar and is hidden below the collapse breakpoint."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible name from `aside_label`."
        }
      ],
      footer: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "footer",
          description: "The optional footer region."
        }
      ]
    ]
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
      }
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "open",
        description: "The sidebar drawer is expanded.",
        selector: ~s([data-element="shell"] [data-element="drawer"][data-state="open"])
      },
      %Meta.State{
        name: "closed",
        description: "The sidebar drawer is collapsed.",
        selector: ~s([data-element="shell"] [data-element="drawer"][data-state="closed"])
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
      root: %{
        "id" => id,
        "data-element" => "shell",
        "data-part" => "root",
        "data-sidebar" => sidebar?,
        "data-sidebar-header" => assigns.sidebar_header != [],
        "data-sidebar-footer" => assigns.sidebar_footer != [],
        "data-aside" => aside?,
        "data-sidebar-position" => assigns.sidebar_position,
        "data-collapse" => assigns.collapse
      },
      skip: %{
        "href" => "##{id}-main",
        "data-part" => "skip"
      },
      banner: slot_class(%{"data-part" => "banner"}, assigns, :banner),
      header: slot_class(%{"data-part" => "header"}, assigns, :header),
      body: %{"data-part" => "body"},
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
      footer: slot_class(%{"data-part" => "footer"}, assigns, :footer)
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

  attr :flint_parts, :map, default: nil, doc: false

  attr :as, :string,
    default: "div",
    doc: "The root element. A plain `div` is the right default for a page scaffold."

  attr :id, :string, default: nil, doc: "Unique component DOM id. Generated when omitted."

  attr :main_as, :string,
    default: "main",
    doc:
      "The main region element. Keep `main` in an app; use `div` when the shell is nested inside an existing main."

  attr :footer_as, :string,
    default: "footer",
    doc: "The footer region element."

  attr :aside_as, :string,
    default: "aside",
    doc:
      "The aside region element. `aside` is a complementary landmark; use `div` for a purely presentational rail."

  attr :aside_label, :string,
    default: "Supplemental",
    doc: "The accessible name of the aside region. Set an empty string to leave it unnamed."

  attr :sidebar_label, :string,
    default: "Navigation",
    doc: "The accessible name of the sidebar drawer panel."

  attr :open, :boolean,
    default: false,
    doc:
      "Whether the sidebar drawer is rendered open. Bind it to an assign to make the server the source of truth."

  attr :skip, :boolean,
    default: true,
    doc: "Whether to render the skip-to-content link."

  attr :skip_label, :string,
    default: "Skip to content",
    doc: "The skip link text."

  attr :close_label, :string,
    default: "Close navigation",
    doc: "The accessible name of the built-in drawer close button."

  attr :sidebar_position, :string,
    values: ~w(start end),
    default: "start",
    doc:
      "The side the sidebar occupies. `end` also moves the sidebar after the main content in DOM order; the aside takes the opposite side."

  attr :collapse, :string,
    values: ~w(always sm md lg xl 2xl never),
    default: "lg",
    doc:
      "The breakpoint below which the sidebar becomes a drawer and the aside is hidden. `always` keeps the drawer at every width; `never` keeps the sidebar in flow and hides the toggle behavior."

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :banner, doc: "A full-width region above the header, such as an announcement." do
    attr :class, :any, doc: "Additional classes for the banner wrapper."
  end

  slot :header, doc: "The header region, normally a `FlintUI.header`." do
    attr :class, :any, doc: "Additional classes for the header wrapper."
  end

  slot :sidebar_header,
    doc: "A pinned region above the scrolling sidebar body, such as a brand row or switcher." do
    attr :class, :any, doc: "Additional classes for the sidebar header region."
  end

  slot :sidebar, doc: "The primary navigation rail, normally a `FlintUI.navlist`." do
    attr :class, :any, doc: "Additional classes for the sidebar wrapper."
  end

  slot :sidebar_footer,
    doc: "A pinned region below the scrolling sidebar body, such as a user menu." do
    attr :class, :any, doc: "Additional classes for the sidebar footer region."
  end

  slot :aside,
    doc: "A supplementary rail opposite the sidebar. It is hidden below the collapse breakpoint." do
    attr :class, :any, doc: "Additional classes for the aside wrapper."
  end

  slot :footer, doc: "An optional footer region." do
    attr :class, :any, doc: "Additional classes for the footer wrapper."
  end

  slot :inner_block, required: true, doc: "The primary content."

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      <a :if={@skip} {@flint_parts[:skip]}>{@skip_label}</a>

      <div :if={@banner != []} {@flint_parts[:banner]}>{render_slot(@banner)}</div>
      <div :if={@header != []} {@flint_parts[:header]}>{render_slot(@header)}</div>

      <div {@flint_parts[:body]}>
        <.dynamic_tag
          :if={@aside != [] and @sidebar != [] and @sidebar_position == "end"}
          tag_name={@aside_as}
          {@flint_parts[:aside]}
        >
          {render_slot(@aside)}
        </.dynamic_tag>

        <.sidebar
          :if={@sidebar != [] and @sidebar_position == "start"}
          flint_parts={@flint_parts}
          id={@id}
          side="start"
          open={@open}
          collapse={@collapse}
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
        </.sidebar>

        <.dynamic_tag tag_name={@main_as} {@flint_parts[:main]}>
          {render_slot(@inner_block)}
        </.dynamic_tag>

        <.dynamic_tag
          :if={@aside != [] and (@sidebar == [] or @sidebar_position == "start")}
          tag_name={@aside_as}
          {@flint_parts[:aside]}
        >
          {render_slot(@aside)}
        </.dynamic_tag>

        <.sidebar
          :if={@sidebar != [] and @sidebar_position == "end"}
          flint_parts={@flint_parts}
          id={@id}
          side="end"
          open={@open}
          collapse={@collapse}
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
        </.sidebar>
      </div>

      <.dynamic_tag :if={@footer != []} tag_name={@footer_as} {@flint_parts[:footer]}>
        {render_slot(@footer)}
      </.dynamic_tag>
    </.dynamic_tag>
    """
  end

  attr :flint_parts, :map, required: true
  attr :id, :string, required: true
  attr :side, :string, required: true
  attr :open, :boolean, default: false
  attr :collapse, :string, required: true
  attr :close_label, :string, required: true
  attr :sidebar_label, :string, required: true

  slot :sidebar_header do
    attr :class, :any
  end

  slot :content, required: true

  slot :sidebar_footer do
    attr :class, :any
  end

  defp sidebar(assigns) do
    ~H"""
    <FlintUI.drawer
      {@flint_parts[:sidebar]}
      id={"#{@id}-sidebar"}
      opened={@open}
      side={@side}
      collapse={@collapse}
      drag="none"
      show_close
      close_label={@close_label}
      aria_label={@sidebar_label}
    >
      <:header :if={@sidebar_header != []} class={slot_class_value(@sidebar_header)}>
        {render_slot(@sidebar_header)}
      </:header>
      {render_slot(@content)}
      <:footer :if={@sidebar_footer != []} class={slot_class_value(@sidebar_footer)}>
        {render_slot(@sidebar_footer)}
      </:footer>
    </FlintUI.drawer>
    """
  end
end
