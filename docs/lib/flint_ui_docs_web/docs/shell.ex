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
          %{
            key: :layout,
            type: :select,
            default: "app",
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
          %{key: :gap, type: :select, default: "md", label: "Gap", values: ~w(none sm md lg)},
          %{key: :inset, type: :boolean, default: false, label: "Inset"}
        ]
      },
      %{tab: :styled, section: :usage, id: :header, title: "Banner and header"},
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
      %{tab: :styled, section: :usage, id: :inset, title: "Inset main"},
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
      ~s|`layout="app"` fills the viewport and lets the main and side rails scroll independently.
      `layout="page"` follows the document and makes the rails sticky under `--fl-shell-offset`.
      `inset` turns main into a rounded panel, and `sidebar_position` moves the whole sidebar column,
      including its DOM order, to the start or end.|
    } />

    <.preview :let={props} {assigns} code={&basic_code/1} canvas_class="h-96 p-4" flush>
      <Components.shell
        id={"#{@preview_id}-shell"}
        layout={props.layout}
        sidebar_position={props.sidebar_position}
        sidebar_size={props.sidebar_size}
        aside_size={props.aside_size}
        gap={props.gap}
        inset={props.inset}
        main_as="div"
        class="fl-rounded-lg fl-border fl-border-default fl-overflow-hidden"
        style="block-size: 100%; min-block-size: 0"
      >
        <:header>
          <Components.header sticky={false} collapse="never">
            <:brand>
              <span class="fl-cluster fl-items-center fl-gap-sm fl-font-semibold">
                <Components.icon name="lucide-box" class="fl-text-toned" /> Acme
              </span>
            </:brand>
            <:actions>
              <Components.button variant="ghost" size="sm">Sign in</Components.button>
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
            <Components.heading as="h2" size="lg">Dashboard</Components.heading>
            <p class="fl-text-toned">
              Main, aside, and footer are semantic regions. The header and sidebar wrappers stay
              plain so Header and Navlist provide the banner and navigation landmarks.
            </p>
            <Components.card>
              <:title>Deployments</:title>
              <:description>Everything is running normally.</:description>
              <p class="fl-text-sm fl-text-toned">No incidents in the last 24 hours.</p>
            </Components.card>
          </Components.stack>
        </Components.container>

        <:aside>
          <div class="fl-stack fl-gap-sm">
            <p class="fl-text-sm fl-font-semibold">On this page</p>
            <a class="docs-link fl-text-sm" href="#usage">Usage</a>
            <a class="docs-link fl-text-sm" href="#behavior">Behavior</a>
            <a class="docs-link fl-text-sm" href="#parts">Parts</a>
          </div>
        </:aside>

        <:footer>
          <p class="fl-text-sm fl-text-muted">Acme workspace</p>
        </:footer>
      </Components.shell>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :drawer} = assigns) do
    ~H"""
    <.prose content={
      ~s|The sidebar is a `FlintUI.drawer`. Below the `collapse` breakpoint it becomes an off-canvas panel; above it, the same markup sits in the grid as a rail. Put `data-drawer-toggle` on any control and point it at the generated sidebar id, `"<shell-id>-sidebar"`. The drawer wires `aria-controls` and `aria-expanded`, moves focus into the panel, makes the other regions inert, and restores focus when it closes.|
    } />
    <.prose content={
      ~s|The built-in close button, the backdrop, Escape, following a link, live navigation, and crossing back above the breakpoint all close it. Drawer styles apply before hydration, so the sidebar never flashes in flow; with scripting disabled CSS keeps it in flow instead of hiding it. Use the `FlintUI.drawer` page when you need a standalone drawer or a bottom sheet with snap points.|
    } />

    <.preview :let={props} {assigns} code={&drawer_code/1} canvas_class="h-96">
      <Components.shell
        id={"#{@preview_id}-drawer-shell"}
        layout="app"
        collapse={props.collapse}
        sidebar_position={props.sidebar_position}
        main_as="div"
        class="fl-rounded-lg fl-border fl-border-default fl-overflow-hidden"
        style="block-size: 100%; min-block-size: 0"
      >
        <:header>
          <Components.header sticky={false} collapse="never">
            <:brand>
              <span class="fl-cluster fl-items-center fl-gap-sm fl-font-semibold">
                <Components.icon name="lucide-box" class="fl-text-toned" /> Acme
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
          <p class="fl-text-sm fl-text-muted">Acme workspace</p>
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
              <Components.icon name="lucide-box" class="fl-text-toned" /> Acme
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
        Snippet.attr("gap", props.gap, "md"),
        Snippet.flag("inset", props.inset)
      ],
      basic_body_code()
    )
  end

  defp basic_body_code do
    """
    <:header>
      <.header sticky={false} collapse="never">
        <:brand>Acme</:brand>
        <:actions><.button size="sm">Sign in</.button></:actions>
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
      <p>The main region owns the page content.</p>
    </.container>

    <:aside>
      <p>On this page</p>
      <a href="#usage">Usage</a>
    </:aside>

    <:footer>Acme workspace</:footer>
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
        <:brand>Acme</:brand>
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
