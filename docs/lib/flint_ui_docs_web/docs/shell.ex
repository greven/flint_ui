defmodule FlintUIDocsWeb.Docs.Shell do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :shell, wide: true

  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Docs.Snippet

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{
        tab: :styled,
        section: :usage,
        id: :basic,
        title: "Usage",
        controls: [
          %{key: :show_banner, type: :checkbox, default: false, label: "Show banner"},
          %{key: :show_header, type: :checkbox, default: true, label: "Show header"},
          %{key: :show_sidebar, type: :checkbox, default: true, label: "Show sidebar"},
          %{key: :show_aside, type: :checkbox, default: false, label: "Show aside"},
          %{key: :show_footer, type: :checkbox, default: false, label: "Show footer"},
          %{
            key: :layout,
            type: :select,
            default: "page",
            label: "Layout",
            values: ~w(page app)
          },
          %{
            key: :sidebar_position,
            type: :select,
            default: "start",
            label: "Sidebar",
            values: ~w(start end)
          },
          %{
            key: :sidebar_size,
            type: :select,
            default: "md",
            label: "Sidebar size",
            values: ~w(sm md lg)
          },
          %{
            key: :aside_size,
            type: :select,
            default: "md",
            label: "Aside size",
            values: ~w(sm md lg)
          },
          %{key: :gap, type: :select, default: "none", label: "Gap", values: ~w(none sm md lg)},
          %{key: :inset, type: :boolean, default: false, label: "Inset"},
          %{key: :dividers, type: :boolean, default: true, label: "Dividers"},
          %{key: :outline, type: :boolean, default: true, label: "Outline"}
        ]
      },
      %{tab: :styled, section: :usage, id: :layout, title: "Page vs app"},
      %{tab: :styled, section: :usage, id: :surfaces, title: "Surfaces"},
      %{
        tab: :styled,
        section: :usage,
        id: :header,
        title: "Banner and header",
        controls: [
          %{key: :sticky_header, type: :checkbox, default: true, label: "Sticky header"}
        ]
      },
      %{
        tab: :styled,
        section: :usage,
        id: :drawer,
        title: "Sidebar drawer",
        controls: [
          %{
            key: :collapse,
            type: :select,
            default: "always",
            label: "Collapse",
            values: ~w(always sm md lg)
          },
          %{
            key: :sidebar_position,
            type: :select,
            default: "start",
            label: "Sidebar",
            values: ~w(start end)
          }
        ]
      },
      %{tab: :styled, section: :usage, id: :inset, title: "Inset panel"},
      %{
        tab: :styled,
        section: :usage,
        id: :sidebar_chrome,
        title: "Sidebar header and footer"
      },
      %{tab: :styled, section: :usage, id: :main_inset, title: "Main content panel"},
      %{tab: :css, section: :layout_inputs, id: :inputs, title: "Layout inputs"}
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content={
      ~s|A shell owns the page regions around your content. Put a `.header` in `:header`, a `.navlist` in `:sidebar`, and the page body in the inner block.
      The shell renders `main`, `aside`, and `footer`; the header and sidebar wrappers stay plain so those components can supply their own landmarks.|
    } />
    <.prose content={
      ~s|`layout` chooses how the shell relates to the page. `inset` moves the body into one rounded surface with a gutter around it while the banner and header stay on the
      page background, and `sidebar_position` moves the whole sidebar column, including its DOM order, to the start or end.|
    } />
    <.prose content={
      ~s|The sidebar, aside, and footer share `--fl-shell-padding`; the main content owns its own padding. Use the same value on the content wrapper so all three regions
      start on the same line.|
    } />

    <.preview
      :let={props}
      {assigns}
      code={&basic_code/1}
      canvas_class="h-96"
      chrome
      fullscreen
    >
      <Components.shell
        id={"#{@preview_id}-shell"}
        class="preview-shell"
        layout={props.layout}
        sidebar_position={props.sidebar_position}
        sidebar_size={props.sidebar_size}
        aside_size={props.aside_size}
        gap={props.gap}
        inset={props.inset}
        dividers={props.dividers}
        outline={props.outline}
        main_as="div"
        style={if props.layout == "app", do: "block-size: 100%; min-block-size: 0"}
      >
        <:banner :if={props.show_banner}>
          <div class="fl-bg-subtle fl-border-b fl-border-default fl-px-lg fl-py-sm fl-text-sm fl-font-medium">
            Banner
          </div>
        </:banner>
        <:header :if={props.show_header}>
          <Components.header sticky={false} collapse="never" surface="transparent">
            <:brand>
              <span class="fl-cluster fl-items-center fl-gap-sm fl-font-semibold">
                <Components.icon name="lucide-box" class="fl-text-toned" /> BoxInc
              </span>
            </:brand>
            <:actions>
              <Components.button variant="ghost" size="sm">Sign in</Components.button>
            </:actions>
          </Components.header>
        </:header>

        <:sidebar :if={props.show_sidebar}>
          <Components.navlist label="Workspace" rail>
            <Components.navlist_item navigate="/dashboard" active>Dashboard</Components.navlist_item>
            <Components.navlist_item navigate="/projects">Projects</Components.navlist_item>
            <Components.navlist_item navigate="/settings">Settings</Components.navlist_item>
          </Components.navlist>
        </:sidebar>

        <Components.container size="3xl" class="fl-py-lg">
          <Components.stack gap="sm">
            <Components.heading as="h2" size="lg">Dashboard</Components.heading>
            <p class="fl-text-toned">
              Main, aside, and footer are semantic regions. The header and sidebar wrappers stay
              plain so Header and Navlist provide the banner and navigation landmarks.
            </p>
            <Components.card variant="strong">
              <:title>Deployments</:title>
              <:description>Everything is running normally.</:description>
              <p class="fl-text-sm fl-text-toned">No incidents in the last 24 hours.</p>
            </Components.card>
          </Components.stack>
        </Components.container>

        <:aside :if={props.show_aside}>
          <div class="fl-stack fl-gap-sm">
            <p class="fl-text-sm fl-font-semibold">On this page</p>
            <a class="docs-link fl-text-sm" href="#usage">Usage</a>
            <a class="docs-link fl-text-sm" href="#behavior">Behavior</a>
            <a class="docs-link fl-text-sm" href="#parts">Parts</a>
          </div>
        </:aside>

        <:footer :if={props.show_footer}>
          <p class="fl-text-sm fl-text-muted">BoxInc workspace</p>
        </:footer>
      </Components.shell>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :layout} = assigns) do
    ~H"""
    <.prose content={
      ~s|`layout="page"` is the default. The shell follows the document flow: the main column sets the page height, the page scrollbar moves everything, and the sidebar and
      aside stick under `--fl-shell-offset`. Use it for documentation, marketing pages, and any shell that lives inside an existing page.|
    } />
    <.prose content={
      ~s|This document-flow versus viewport-frame split is the common app-shell pattern: `page` lets the document scroll, while `app` gives the shell its own
      viewport frame and scroll region.|
    } />
    <.prose content={
      ~s|`page` expects the shell to grow in block size, so leave its height unconstrained. The sticky rails are viewport-sized; inside a height-constrained box
      they outgrow the body and paint over the footer. That bounded case is what `app` is for.|
    } />
    <.prose content={
      ~s|`layout="app"` makes the shell a viewport-sized app frame (`100dvh`). The header and footer stay in place while the main region and side rails scroll independently.
      Use it for dashboards, editors, and tools, and give it a bounded height when it is embedded in normal flow.|
    } />
    <.prose content={
      ~s|In both layouts the sidebar is the same `FlintUI.drawer`: above `collapse` it is an in-flow rail, and below it the rail becomes an off-canvas panel.
      `page` keeps the rail sticky; `app` lets the rail scroll inside the frame.|
    } />
    <.prose content={
      ~s|Rails chain scroll gestures into the page in `page` layout: once a rail reaches its end, the rest of the gesture continues into the content. In `app` layout
      each region contains its own scroll, so a rail never moves an adjacent pane. Overlay drawers, modals, menus, and scroll areas always contain.|
    } />
    """
  end

  def render_section(%{section: :usage, id: :surfaces} = assigns) do
    ~H"""
    <.prose content={
      ~s|`surface` sets the neutral fill behind the shell content, or behind the body panel when `inset` is set. `sidebar_surface` and `aside_surface` override the fill for
      their rails, so a page that already has a background can opt the rails out with `transparent`. The in-flow rail becomes transparent;
      the off-canvas drawer keeps its own opaque surface. Borders stay in place unless you remove them.|
    } />
    <.prose content={
      ~s|Use `solid` for the page surface, `soft` and `strong` for the next neutral steps, and `transparent` to let the surrounding page show through.
      The docs site uses transparent shell and rail surfaces because the app shell already paints the page.|
    } />
    <.prose content={
      ~s|`dividers={false}` removes the hairlines between the in-flow sidebar, main content, aside, and footer without changing any surface;
      the off-canvas drawer keeps its border. `outline={false}` removes only the outer border of the inset panel, leaving the rail and footer dividers alone.|
    } />
    """
  end

  def render_section(%{section: :usage, id: :header} = assigns) do
    ~H"""
    <.prose content={
      ~s|The header slot is a plain wrapper. To make a page-layout header stick, put the sticky positioning on the slot itself, for example
      `<:header class="fl-sticky fl-top-0 fl-z-20">`, and keep the header static with `sticky={false}`. A sticky component inside the slot cannot outlive its wrapper,
      so the wrapper is the element that must stick. Set `--fl-shell-offset` to the header's block size so the sidebar and aside rails
      stop below it; the bar height follows its content, so measure it or derive the offset from the same control size and padding you use in the header.
      The docs site uses this pattern for its two-row site header.|
    } />
    <.prose content={
      ~s|The header keeps its own bottom border. Pass `outline={false}` to the header when the bar should blend into the body; shell's `outline`
      prop only controls the inset panel edge.|
    } />

    <.preview
      :let={props}
      {assigns}
      code={&sticky_header_code/1}
      canvas_class="h-96"
      chrome
      fullscreen
    >
      <Components.shell
        id={"#{@preview_id}-sticky-shell"}
        class="preview-shell"
        layout="page"
        collapse="never"
        main_as="div"
        style="--fl-shell-offset: 3.5rem"
      >
        <:header class={props.sticky_header && "fl-sticky fl-top-0 fl-z-20"}>
          <Components.header sticky={false} collapse="never">
            <:brand>
              <span class="fl-cluster fl-items-center fl-gap-sm fl-font-semibold">
                <Components.icon name="lucide-box" class="fl-text-toned" /> BoxInc
              </span>
            </:brand>
            <:actions>
              <Components.button variant="ghost" size="sm">Sign in</Components.button>
            </:actions>
          </Components.header>
        </:header>

        <Components.container size="md" class="fl-py-lg">
          <Components.stack gap="sm">
            <Components.heading as="h2" size="lg">Sticky header</Components.heading>
            <p class="fl-text-toned">
              Scroll this panel. The slot wrapper owns the sticky positioning, so it stays at the
              top of the scroll container.
            </p>
            <p :for={n <- 1..8} class="fl-text-toned">
              Section {n}. The header inside the wrapper stays static because a sticky child cannot
              leave its parent.
            </p>
          </Components.stack>
        </Components.container>
      </Components.shell>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :inset} = assigns) do
    ~H"""
    <.prose content={
      ~s|`inset` moves the body — sidebar, main content, and aside — into one rounded, bordered panel with a gutter around it, and the footer joins the bottom edge of the same panel.
      The banner and header stay outside on the page background, so the shell reads as an app frame rather than a single boxed page.|
    } />
    <.prose content={
      ~s|The shell canvas becomes transparent in this mode: the page supplies the color around the panel and `surface` picks the panel fill,
      so `transparent` keeps the outline without a fill. Set `--fl-shell-inset` to change the gutter; it defaults to `0.5rem`.
      Use `outline={false}` to keep the rounded surface without its outer border. In the `app` layout the panel keeps its border in view while
      the main region scrolls inside it.|
    } />

    <.preview {assigns} code={&inset_code/1} canvas_class="h-96" chrome fullscreen>
      <Components.shell
        id={"#{@preview_id}-inset-shell"}
        layout="app"
        collapse="never"
        inset
        main_as="div"
        style="block-size: 100%; min-block-size: 0"
      >
        <:header>
          <div class="fl-flex fl-items-center fl-justify-between fl-gap-lg fl-px-lg fl-py-sm">
            <span class="fl-text-sm fl-font-semibold">BoxInc</span>
            <span class="fl-text-xs fl-text-muted">Workspace</span>
          </div>
        </:header>

        <:sidebar>
          <Components.navlist label="Workspace" rail>
            <Components.navlist_item navigate="/dashboard" active>Dashboard</Components.navlist_item>
            <Components.navlist_item navigate="/projects">Projects</Components.navlist_item>
            <Components.navlist_item navigate="/settings">Settings</Components.navlist_item>
          </Components.navlist>
        </:sidebar>

        <Components.container size="md" class="fl-py-lg">
          <Components.stack gap="sm">
            <Components.heading as="h2" size="lg">Dashboard</Components.heading>
            <p class="fl-text-toned">
              The body sits off the page edges as one rounded surface, so the header stays on the
              page background.
            </p>
          </Components.stack>
        </Components.container>

        <:aside>
          <div class="fl-stack fl-gap-sm">
            <p class="fl-text-sm fl-font-semibold">On this page</p>
            <p class="fl-text-sm fl-text-toned">Inside the same panel.</p>
          </div>
        </:aside>

        <:footer>
          <p class="fl-text-sm fl-text-muted">BoxInc workspace</p>
        </:footer>
      </Components.shell>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :sidebar_chrome} = assigns) do
    ~H"""
    <.prose content={
      ~s|`:sidebar_header` and `:sidebar_footer` are pinned regions inside the sidebar drawer: the header sits above the scrolling nav and the footer stays at the bottom. Use them for a brand row, a workspace switcher, or a user menu; both stay in place while a long nav scrolls.|
    } />

    <.preview {assigns} code={sidebar_chrome_code()} canvas_class="preview-app" chrome fullscreen>
      <Components.shell
        id={"#{@preview_id}-chrome-shell"}
        layout="app"
        collapse="never"
        main_as="div"
      >
        <:sidebar_header>
          <div class="fl-flex fl-items-center fl-gap-sm fl-font-semibold">
            <Components.icon name="lucide-box" class="fl-text-toned" /> BoxInc
          </div>
        </:sidebar_header>

        <:sidebar>
          <Components.navlist label="Workspace" rail>
            <Components.navlist_item navigate="/dashboard" active>Dashboard</Components.navlist_item>
            <Components.navlist_item navigate="/projects">Projects</Components.navlist_item>
            <Components.navlist_item navigate="/team">Team</Components.navlist_item>
          </Components.navlist>
        </:sidebar>

        <:sidebar_footer>
          <div class="fl-text-sm fl-text-muted">ada@lovelace.io</div>
        </:sidebar_footer>

        <div class="fl-p-lg">
          <p class="fl-text-sm fl-text-toned">
            The header and footer stay pinned while the sidebar navigation scrolls.
          </p>
        </div>
      </Components.shell>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :main_inset} = assigns) do
    ~H"""
    <.prose content={
      ~s|`main_inset` panels the main region only, leaving the sidebar and aside flush. The gutter follows `--fl-shell-inset` and the border follows `--fl-shell-divider`; `outline={false}` keeps the rounded surface without the border. It is ignored when the whole-body `inset` is also set.|
    } />

    <.preview {assigns} code={main_inset_code()} canvas_class="preview-app" chrome fullscreen>
      <Components.shell
        id={"#{@preview_id}-main-inset-shell"}
        layout="app"
        main_inset
        collapse="never"
        main_as="div"
      >
        <:sidebar>
          <Components.navlist label="Workspace" rail>
            <Components.navlist_item navigate="/dashboard" active>Dashboard</Components.navlist_item>
            <Components.navlist_item navigate="/projects">Projects</Components.navlist_item>
          </Components.navlist>
        </:sidebar>

        <div class="fl-p-lg">
          <h2 class="fl-text-lg fl-font-semibold">Main panel</h2>
          <p class="fl-mt-sm fl-text-sm fl-text-toned">
            Only the main region gets the gutter, border, and rounded corners.
          </p>
        </div>
      </Components.shell>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :drawer} = assigns) do
    ~H"""
    <.prose content={
      ~s|The sidebar is a `FlintUI.drawer`. Below the `collapse` breakpoint it becomes an off-canvas panel; above it, the same markup sits in the grid as a rail.
      Put `data-drawer-toggle` on any control and point it at the generated sidebar id, `"<shell-id>-sidebar"`. The drawer wires `aria-controls` and `aria-expanded`,
      moves focus into the panel, makes the other regions inert, and restores focus when it closes.|
    } />
    <.prose content={
      ~s|The built-in close button, the backdrop, Escape, following a link, live navigation, and crossing back above the breakpoint all close it.
      Drawer styles apply before hydration, so the sidebar never flashes in flow; with scripting disabled CSS keeps it in flow instead of hiding it.
      Use the `FlintUI.drawer` page when you need a standalone drawer or a bottom sheet with snap points.|
    } />
    <.prose content={
      ~s|The in-flow rail uses `--fl-shell-sidebar-size`; the off-canvas drawer uses `--fl-shell-sidebar-drawer-size`, which defaults to the rail size. Set the drawer size when the rail is fluid, such as `clamp(15rem, 24%, 22rem)`, so the mobile panel keeps a usable width.|
    } />
    <.prose content={
      ~s|The `collapse` value and the CSS breakpoint are the same contract. Custom CSS must use the matching media query: `sm` is 40rem, `md` is 48rem, `lg` is 64rem, `xl` is 80rem, and `2xl` is 96rem; `always` overlays at every width and `never` stays in flow. The shell publishes `data-collapse` so custom selectors can stay scoped to the mode.|
    } />

    <.preview :let={props} {assigns} code={&drawer_code/1} canvas_class="h-96" chrome fullscreen>
      <Components.shell
        id={"#{@preview_id}-drawer-shell"}
        layout="app"
        collapse={props.collapse}
        sidebar_position={props.sidebar_position}
        main_as="div"
        style="block-size: 100%; min-block-size: 0"
      >
        <:header>
          <Components.header sticky={false} collapse="never">
            <:brand>
              <span class="fl-cluster fl-items-center fl-gap-sm fl-font-semibold">
                <Components.icon name="lucide-box" class="fl-text-toned" /> BoxInc
              </span>
            </:brand>
            <:actions>
              <Components.button
                variant="surface"
                size="sm"
                data-drawer-toggle={"#{@preview_id}-drawer-shell-sidebar"}
                aria-label="Toggle navigation"
              >
                Menu
              </Components.button>
            </:actions>
          </Components.header>
        </:header>

        <:sidebar>
          <Components.navlist label="Workspace" rail>
            <Components.navlist_item navigate="/dashboard" active>Dashboard</Components.navlist_item>
            <Components.navlist_item navigate="/projects">Projects</Components.navlist_item>
            <Components.navlist_item navigate="/settings">Settings</Components.navlist_item>
          </Components.navlist>
        </:sidebar>

        <Components.container size="md" class="fl-py-lg">
          <Components.stack gap="sm">
            <Components.heading as="h2" size="lg">Resize the preview</Components.heading>
            <p class="fl-text-toned">
              With `collapse="always"` the sidebar starts as a drawer at every width. Open it with
              the Menu button, then close it with Escape, the backdrop, or the close button.
            </p>
          </Components.stack>
        </Components.container>

        <:footer>
          <p class="fl-text-sm fl-text-muted">BoxInc workspace</p>
        </:footer>
      </Components.shell>
    </.preview>
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <Components.shell
      id={"#{@parts_id}-shell"}
      layout="page"
      collapse="never"
      main_as="div"
      class="fl-w-full fl-rounded-lg fl-border fl-border-default fl-overflow-hidden"
    >
      <:banner>
        <div class="fl-bg-subtle fl-border-b fl-border-default fl-px-lg fl-py-sm fl-text-sm fl-font-medium">
          Banner
        </div>
      </:banner>

      <:header>
        <Components.header sticky={false} collapse="never">
          <:brand>
            <span class="fl-cluster fl-items-center fl-gap-sm fl-font-semibold">
              <Components.icon name="lucide-box" class="fl-text-toned" /> BoxInc
            </span>
          </:brand>
          <:nav>
            <Components.navbar label="Primary">
              <Components.navbar_item navigate="/">Home</Components.navbar_item>
              <Components.navbar_item navigate="/docs">Docs</Components.navbar_item>
            </Components.navbar>
          </:nav>
          <:actions>
            <Components.button size="sm">Sign in</Components.button>
          </:actions>
        </Components.header>
      </:header>

      <:sidebar>
        <Components.navlist label="Workspace" rail>
          <Components.navlist_item navigate="/dashboard" active>Dashboard</Components.navlist_item>
          <Components.navlist_item navigate="/projects">Projects</Components.navlist_item>
        </Components.navlist>
      </:sidebar>

      <Components.container size="md" class="fl-py-lg">
        <Components.stack gap="sm">
          <Components.heading as="h2" size="lg">Main</Components.heading>
          <p class="fl-text-toned">The inner block renders inside the main region.</p>
        </Components.stack>
      </Components.container>

      <:aside>
        <div class="fl-stack fl-gap-sm">
          <p class="fl-text-sm fl-font-semibold">Aside</p>
          <p class="fl-text-sm fl-text-toned">Supplementary content.</p>
        </div>
      </:aside>

      <:footer>
        <p class="fl-text-sm fl-text-muted">Footer</p>
      </:footer>
    </Components.shell>
    """
  end

  defp basic_code(props) do
    Snippet.tag(
      ".shell",
      [
        Snippet.attr("layout", props.layout, "page"),
        Snippet.attr("sidebar_position", props.sidebar_position, "start"),
        Snippet.attr("sidebar_size", props.sidebar_size, "md"),
        Snippet.attr("aside_size", props.aside_size, "md"),
        Snippet.attr("gap", props.gap, "none"),
        Snippet.flag("inset", props.inset),
        Snippet.attr("dividers", props.dividers, true),
        Snippet.attr("outline", props.outline, true)
      ],
      basic_body_code(props)
    )
  end

  defp basic_body_code(props) do
    [
      props.show_banner &&
        """
        <:banner>
          <p>Announcement</p>
        </:banner>
        """,
      props.show_header &&
        """
        <:header>
          <.header sticky={false} collapse="never" surface="transparent">
            <:brand>BoxInc</:brand>
            <:actions><.button size="sm">Sign in</.button></:actions>
          </.header>
        </:header>
        """,
      props.show_sidebar &&
        """
        <:sidebar>
          <.navlist label="Workspace" rail>
            <.navlist_item navigate="/dashboard" active>Dashboard</.navlist_item>
            <.navlist_item navigate="/projects">Projects</.navlist_item>
          </.navlist>
        </:sidebar>
        """,
      """
      <.container size="md">
        <h1>Dashboard</h1>
        <p>The main region owns the page content.</p>
      </.container>
      """,
      props.show_aside &&
        """
        <:aside>
          <p>On this page</p>
          <a href="#usage">Usage</a>
        </:aside>
        """,
      props.show_footer && "<:footer>BoxInc workspace</:footer>"
    ]
    |> Enum.reject(&(&1 in [nil, false]))
    |> Enum.map_join("\n\n", &String.trim/1)
  end

  defp sticky_header_code(props) do
    Snippet.tag(
      ".shell",
      [
        Snippet.attr("layout", "page", "page"),
        ~s(collapse="never"),
        Snippet.attr("style", "--fl-shell-offset: 3.5rem")
      ],
      sticky_header_body_code(props)
    )
  end

  defp sticky_header_body_code(props) do
    header =
      if props.sticky_header do
        ~s(<:header class="fl-sticky fl-top-0 fl-z-20">)
      else
        "<:header>"
      end

    """
    #{header}
      <.header sticky={false} collapse="never">
        <:brand>BoxInc</:brand>
        <:actions><.button size="sm">Sign in</.button></:actions>
      </.header>
    </:header>

    <.container size="md">
      <h1>Sticky header</h1>
      <p>Scroll the panel: the slot wrapper stays put and the header inside stays static.</p>
    </.container>
    """
    |> String.trim()
  end

  defp sidebar_chrome_code do
    Snippet.tag(
      ".shell",
      [~s(layout="app"), ~s(collapse="never")],
      """
      <:sidebar_header>
        <div class="brand">BoxInc</div>
      </:sidebar_header>

      <:sidebar>
        <.navlist label="Workspace" rail>
          <.navlist_item navigate="/dashboard" active>Dashboard</.navlist_item>
          <.navlist_item navigate="/projects">Projects</.navlist_item>
        </.navlist>
      </:sidebar>

      <:sidebar_footer>
        <div class="account">ada@lovelace.io</div>
      </:sidebar_footer>

      <.container size="md">
        <h1>Dashboard</h1>
      </.container>
      """
    )
  end

  defp main_inset_code do
    Snippet.tag(
      ".shell",
      [~s(layout="app"), "main_inset", ~s(collapse="never")],
      """
      <:sidebar>
        <.navlist label="Workspace" rail>
          <.navlist_item navigate="/dashboard" active>Dashboard</.navlist_item>
          <.navlist_item navigate="/projects">Projects</.navlist_item>
        </.navlist>
      </:sidebar>

      <.container size="md">
        <h1>Main panel</h1>
      </.container>
      """
    )
  end

  defp inset_code(_props) do
    Snippet.tag(".shell", ["inset", ~s(collapse="never")], inset_body_code())
  end

  defp inset_body_code do
    """
    <:header>
      <div class="app-header">BoxInc</div>
    </:header>

    <:sidebar>
      <.navlist label="Workspace" rail>
        <.navlist_item navigate="/dashboard" active>Dashboard</.navlist_item>
        <.navlist_item navigate="/projects">Projects</.navlist_item>
      </.navlist>
    </:sidebar>

    <.container size="md">
      <h1>Dashboard</h1>
      <p>The body sits in its own panel.</p>
    </.container>

    <:aside>
      <p>On this page</p>
    </:aside>

    <:footer>BoxInc workspace</:footer>
    """
    |> String.trim()
  end

  defp drawer_code(props) do
    Snippet.tag(
      ".shell",
      [
        ~s(id="app-shell"),
        Snippet.attr("layout", "app", "page"),
        Snippet.attr("collapse", props.collapse, "lg"),
        Snippet.attr("sidebar_position", props.sidebar_position, "start")
      ],
      drawer_body_code()
    )
  end

  defp drawer_body_code do
    """
    <:header>
      <.header sticky={false} collapse="never">
        <:brand>BoxInc</:brand>
        <:actions>
          <button data-drawer-toggle="app-shell-sidebar">Menu</button>
        </:actions>
      </.header>
    </:header>

    <:sidebar>
      <.navlist label="Workspace" rail>
        <.navlist_item navigate="/dashboard" active>Dashboard</.navlist_item>
        <.navlist_item navigate="/projects">Projects</.navlist_item>
      </.navlist>
    </:sidebar>

    <.container size="md">
      <h1>Dashboard</h1>
    </.container>
    """
    |> String.trim()
  end
end
