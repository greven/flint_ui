defmodule FlintUIDocsWeb.Docs.Header do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :header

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
        title: "Usage"
      },
      %{
        tab: :styled,
        section: :usage,
        id: :size,
        title: "Size",
        controls: [
          %{key: :size, type: :select, default: "md", label: "Size", values: ~w(sm md lg)}
        ]
      },
      %{
        tab: :styled,
        section: :usage,
        id: :container,
        title: "Container"
      },
      %{
        tab: :styled,
        section: :usage,
        id: :surface,
        title: "Surface",
        controls: [
          %{key: :surface, type: :select, default: "solid", label: "Surface"},
          %{key: :outline, type: :boolean, default: true, label: "Outline"},
          %{key: :blur, type: :boolean, default: true, label: "Blur"}
        ]
      },
      %{
        tab: :styled,
        section: :usage,
        id: :mobile,
        title: "Mobile Menu",
        controls: [
          %{key: :toggle_position, type: :select, default: "end", label: "Toggle"},
          %{key: :collapse, type: :select, default: "always", label: "Collapse"}
        ]
      },
      %{
        tab: :styled,
        section: :usage,
        id: :regions,
        title: "Responsive Regions"
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content={
      ~s|A header is a page-level bar with brand, navigation, and action zones. The navigation collapses into a toggle panel below the breakpoint;
      put a `.navbar` in `:nav` and the header handles the rest.|
    } />

    <.preview {assigns} code={usage_code()} canvas_class="min-h-82" flush>
      <div class="fl-w-full">
        <Components.header>
          <:brand>
            <.link navigate="/" class="fl-cluster fl-items-center fl-gap-sm">
              <Components.icon name="lucide-box" class="text-toned" /> Box
            </.link>
          </:brand>

          <:nav>
            <Components.navbar label="Primary">
              <Components.navbar_item navigate="/">Home</Components.navbar_item>
              <Components.navbar_item navigate="/pricing">Pricing</Components.navbar_item>
              <Components.navbar_item navigate="/docs">Docs</Components.navbar_item>
            </Components.navbar>
          </:nav>

          <:actions>
            <Components.button variant="ghost">Sign in</Components.button>
            <Components.button>Get started</Components.button>
          </:actions>
        </Components.header>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :size} = assigns) do
    ~H"""
    <.prose content={
      ~s|`size` controls the height of the bar. `sm` is a slim utility bar, `md` is the default site header, and `lg` gives a page title and its actions more room. The surface, border, and mobile panel do not change.|
    } />

    <.preview :let={props} {assigns} code={&size_code/1} flush>
      <div class="fl-w-full">
        <Components.header size={props.size} sticky={false}>
          <:brand>
            <.link navigate="/" class="fl-cluster fl-items-center fl-gap-sm">
              <Components.icon name="lucide-box" class="fl-text-toned" /> Box
            </.link>
          </:brand>

          <:nav>
            <Components.navbar label="Primary" variant="minimal" color="primary">
              <Components.navbar_item navigate="/" active>Home</Components.navbar_item>
              <Components.navbar_item navigate="/pricing">Pricing</Components.navbar_item>
              <Components.navbar_item navigate="/docs">Docs</Components.navbar_item>
            </Components.navbar>
          </:nav>

          <:actions>
            <Components.button variant="ghost" size="sm">Sign in</Components.button>
            <Components.button size="sm">Get started</Components.button>
          </:actions>
        </Components.header>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :container} = assigns) do
    ~H"""
    <.prose content={
      ~s|Set `container` to cap the bar and secondary row content at `--fl-header-container-size` and center it. The rows, the surface, the divider above the secondary row, and the bottom border stay full width, so a sticky bar can span the viewport while its content lines up with the page container below.|
    } />
    <.prose content={
      ~s|The default cap is `--fl-container-7xl` and the default padding is `--fl-spacing-lg`. Set `--fl-header-container-size` and `--fl-header-padding-inline` on the header to match the page container, including its responsive padding. The preview uses a narrow cap so the effect is visible.|
    } />
    <.prose content={
      ~s|When the secondary row holds a section navbar, set `bleed` on it so the first item's icon lines up with the brand on the container edge; the item padding moves into the gutter instead of sitting inside the content line.|
    } />

    <.preview {assigns} code={container_code()} canvas_class="fl-p-0">
      <div class="fl-w-full fl-bg-subtle fl-p-md">
        <Components.header
          id={"#{@preview_id}-container-header"}
          container
          surface="solid"
          sticky={false}
          size="sm"
          collapse="never"
          class="fl-rounded-md fl-overflow-hidden"
          style="--fl-header-container-size: 32rem; --fl-header-padding-inline: var(--fl-spacing-md)"
        >
          <:brand>
            <Components.icon name="lucide-box" class="fl-text-toned" /> FlintUI
          </:brand>

          <:nav>
            <Components.navbar label="Primary">
              <Components.navbar_item navigate="/">Home</Components.navbar_item>
              <Components.navbar_item navigate="/docs" active>Docs</Components.navbar_item>
              <Components.navbar_item navigate="/pricing">Pricing</Components.navbar_item>
            </Components.navbar>
          </:nav>

          <:actions>
            <Components.button size="xs">Sign in</Components.button>
          </:actions>
        </Components.header>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :mobile} = assigns) do
    ~H"""
    <.prose content={
      ~s|Below the breakpoint the navigation expands into a full-width sheet under the bar. The sheet stays in the header flow,
      so it pushes the page down instead of floating over it and cannot be clipped by a scrolling ancestor.
      Put the mobile content in `:mobile` and keep `:nav` for the desktop navigation; the panel then
      follows the toggle in reading order.|
    } />
    <.prose content={
      ~s|`toggle_position` chooses the toggle edge. The preview uses `collapse="always"` so the mobile layout stays visible at any width;
      open the toggle to see the sheet. The default hamburger morphs into a close mark.
      Set `toggle_icon` and `toggle_icon_open` to use your own icon set instead.|
    } />

    <.preview :let={props} {assigns} code={&mobile_code/1} canvas_class="min-h-48" flush collapsed>
      <div class="fl-w-full">
        <Components.header
          id={"#{@preview_id}-mobile-header"}
          collapse={props.collapse}
          toggle_position={props.toggle_position}
          sticky={false}
        >
          <:brand>
            <.link navigate="/" class="fl-cluster fl-items-center fl-gap-sm">
              <Components.icon name="lucide-box" class="text-toned" /> Box
            </.link>
          </:brand>

          <:nav>
            <Components.navbar label="Primary">
              <Components.navbar_item navigate="/">Home</Components.navbar_item>
              <Components.navbar_item navigate="/pricing">Pricing</Components.navbar_item>
              <Components.navbar_item navigate="/docs">Docs</Components.navbar_item>
            </Components.navbar>
          </:nav>

          <:actions class="fl-hidden fl-md-flex">
            <Components.button variant="ghost" size="sm">Sign in</Components.button>
            <Components.button size="sm">Get started</Components.button>
          </:actions>

          <:mobile>
            <Components.navbar label="Mobile">
              <Components.navbar_item navigate="/" icon="lucide-house">Home</Components.navbar_item>
              <Components.navbar_item navigate="/pricing" icon="lucide-dollar-sign">
                Pricing
              </Components.navbar_item>
              <Components.navbar_item navigate="/docs" icon="lucide-file-text">
                Docs
              </Components.navbar_item>
            </Components.navbar>

            <div class="fl-border-t fl-border-default fl-pt-md fl-stack fl-gap-sm">
              <div class="fl-my-sm fl-cluster fl-items-center fl-gap-sm">
                <Components.avatar alt="Tim Apple" color="initials" size="sm" />
                <div class="fl-stack fl-gap-0">
                  <span class="fl-text-sm fl-font-semibold">Tim Apple</span>
                  <span class="fl-text-xs fl-text-muted">tim@apple.com</span>
                </div>
              </div>
              <Components.button variant="ghost" size="sm" class="fl-w-full fl-justify-start">
                Your profile
              </Components.button>
              <Components.button variant="ghost" size="sm" class="fl-w-full fl-justify-start">
                Settings
              </Components.button>
              <Components.button variant="ghost" size="sm" class="fl-w-full fl-justify-start">
                Sign out
              </Components.button>
            </div>
          </:mobile>
        </Components.header>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :regions} = assigns) do
    ~H"""
    <.prose content={
      ~s|The header regions (slots) are grid items with named areas, so hiding one at a breakpoint leaves the rest in place. Each region slot accepts a
      `class` that lands on its wrapper, so you can hide or restyle a region with the responsive `fl-*` display utilities (or other utility frameworks
      like TailwindCSS) without wrapping its content. For anything the utilities cannot express, target the documented `data-part` hook from your app CSS.|
    } />

    <.preview {assigns} codes={[heex: responsive_heex(), css: responsive_css()]} code_only />
    """
  end

  def render_section(%{section: :usage, id: :surface} = assigns) do
    ~H"""
    <.prose content={
      ~s|A header paints a neutral surface. `solid` is the page surface, `soft` and `strong` step up the tint, and `transparent` drops the
      fill while keeping the bottom border. Set `outline={false}` to drop the bottom border so the header can blend into the content below;
      the rules above the secondary row and the mobile panel are internal dividers and stay. Set `--fl-header-border: transparent` to remove every rule.|
    } />
    <.prose content={
      ~s|Add `blur` to frost the selected surface: the fill becomes translucent and content scrolling behind the sticky bar softens.
      `surface="solid" blur` is the common glass header. `surface="transparent"` has no fill of its own, so its frost uses the page background instead; use it for a bar that sits directly on the page.
      When backdrop blur is unavailable or the user prefers reduced transparency, the header falls back to the opaque surface (the page background for a transparent surface).
      The mobile sheet inherits the header surface, so it stays readable while it expands the header. Scroll the preview to see the effect.|
    } />

    <.preview :let={props} {assigns} code={&surface_code/1} canvas_class="h-64" flush collapsed>
      <div class="fl-h-full fl-overflow-y-auto">
        <Components.header
          id={"#{@preview_id}-surface-header"}
          surface={props.surface}
          outline={props.outline}
          blur={props.blur}
          collapse="never"
        >
          <:brand>
            <.link navigate="/" class="fl-cluster fl-items-center fl-gap-sm">
              <Components.icon name="lucide-box" class="text-toned" /> Box
            </.link>
          </:brand>

          <:nav>
            <Components.navbar label="Primary" size="sm">
              <Components.navbar_item navigate="/">Home</Components.navbar_item>
              <Components.navbar_item navigate="/pricing">Pricing</Components.navbar_item>
              <Components.navbar_item navigate="/docs">Docs</Components.navbar_item>
            </Components.navbar>
          </:nav>

          <:actions>
            <Components.button variant="ghost" size="sm">Sign in</Components.button>
            <Components.button size="sm">Get started</Components.button>
          </:actions>
        </Components.header>

        <div class="h-96 fl-stack fl-items-center fl-gap-md fl-p-lg">
          <Components.alert class="fl-w-fit fl-mt-lg" color="sky" border="dashed">
            <div class="fl-cluster fl-gap-sm">
              <Components.icon name="ph-mouse-duotone" class="fl-animate-pulse" />
              Scroll behind the header!
            </div>
          </Components.alert>
          <p class="fl-mt-md fl-text-sm fl-text-toned">
            The selected surface frosts the content as it passes under the sticky bar.
          </p>
          <p class="fl-text-sm fl-text-muted">
            Use the controls to compare the neutral steps, transparency, and blur.
          </p>
        </div>
      </div>
    </.preview>
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="fl-w-full">
      <Components.header
        id={"#{@parts_id}-header"}
        collapse="never"
        sticky={false}
        class="fl-rounded-lg"
      >
        <:brand>
          <span class="fl-font-semibold">BoxInc</span>
        </:brand>

        <:nav>
          <Components.navbar label="Primary">
            <Components.navbar_item navigate="/">Home</Components.navbar_item>
            <Components.navbar_item navigate="/pricing">Pricing</Components.navbar_item>
          </Components.navbar>
        </:nav>

        <:actions>
          <Components.button size="sm">Sign in</Components.button>
        </:actions>

        <:secondary>
          <p class="fl-py-sm fl-text-sm fl-text-toned">Secondary row</p>
        </:secondary>
      </Components.header>
    </div>
    """
  end

  defp usage_code do
    Snippet.tag(".header", [], header_body_code())
  end

  defp surface_code(props) do
    Snippet.tag(
      ".header",
      [
        Snippet.attr("surface", props.surface, "solid"),
        Snippet.attr("outline", props.outline, true),
        Snippet.flag("blur", props.blur)
      ],
      header_body_code()
    )
  end

  defp size_code(props) do
    Snippet.tag(
      ".header",
      [Snippet.attr("size", props.size, "md")],
      """
      <:brand>BoxInc</:brand>
      <:nav>
        <.navbar label="Primary" variant="minimal" color="primary">
          <.navbar_item navigate="/" active>Home</.navbar_item>
          <.navbar_item navigate="/pricing">Pricing</.navbar_item>
        </.navbar>
      </:nav>
      <:actions><.button size="sm">Sign in</.button></:actions>
      """
    )
  end

  defp container_code do
    Snippet.tag(
      ".header",
      [
        "container",
        ~s|style="--fl-header-container-size: 32rem; --fl-header-padding-inline: var(--fl-spacing-md)"|
      ],
      """
      <:brand><.icon name="lucide-box" class="fl-text-toned" /> FlintUI</:brand>
      <:nav>
        <.navbar label="Primary">
          <.navbar_item navigate="/">Home</.navbar_item>
          <.navbar_item navigate="/docs" active>Docs</.navbar_item>
          <.navbar_item navigate="/pricing">Pricing</.navbar_item>
        </.navbar>
      </:nav>
      <:actions><.button size="xs">Sign in</.button></:actions>
      """
    )
  end

  defp mobile_code(props) do
    Snippet.tag(
      ".header",
      [
        Snippet.attr("collapse", props.collapse, "always"),
        Snippet.attr("toggle_position", props.toggle_position, "end")
      ],
      mobile_body_code()
    )
  end

  defp mobile_body_code do
    (header_body_code() <>
       """


       <:mobile>
         <.navbar label="Mobile">
           <.navbar_item navigate="/" icon="lucide-house">Home</.navbar_item>
           <.navbar_item navigate="/pricing" icon="lucide-dollar-sign">Pricing</.navbar_item>
           <.navbar_item navigate="/docs" icon="lucide-file-text">Docs</.navbar_item>
         </.navbar>

         <div class="fl-border-t fl-border-default fl-pt-md fl-stack fl-gap-sm">
           <div class="fl-my-sm fl-cluster fl-items-center fl-gap-sm">
             <.avatar alt="Tim Apple" color="initials" size="sm" />
             <div class="fl-stack fl-gap-0">
               <span class="fl-text-sm fl-font-semibold">Tim Apple</span>
               <span class="fl-text-xs fl-text-muted">tim@apple.com</span>
             </div>
           </div>
           <.button variant="ghost" size="sm" class="fl-w-full fl-justify-start">
             Your profile
           </.button>
           <.button variant="ghost" size="sm" class="fl-w-full fl-justify-start">
             Settings
           </.button>
           <.button variant="ghost" size="sm" class="fl-w-full fl-justify-start">
             Sign out
           </.button>
         </div>
       </:mobile>
       """)
    |> String.trim()
  end

  defp responsive_heex do
    """
    <.header>
      <:brand>BoxInc</:brand>

      <:nav>
        <.navbar label="Primary">
          <.navbar_item navigate="/">Home</.navbar_item>
        </.navbar>
      </:nav>

      <:actions class="fl-hidden fl-md-flex">
        <.button>Sign in</.button>
      </:actions>
    </.header>
    """
    |> String.trim()
  end

  defp responsive_css do
    """
    /* Or hide the actions below md from your app CSS. */
    @media (max-width: 47.999rem) {
      [data-element="header"] [data-part="actions"] {
        display: none;
      }
    }
    """
    |> String.trim()
  end

  defp header_body_code do
    """
    <:brand>
      <.link navigate="/" class="fl-cluster fl-items-center fl-gap-sm">
        <.icon name="lucide-box" class="text-toned" /> Box
      </.link>
    </:brand>

    <:nav>
      <.navbar label="Primary">
        <.navbar_item navigate="/">Home</.navbar_item>
        <.navbar_item navigate="/pricing">Pricing</.navbar_item>
        <.navbar_item navigate="/docs">Docs</.navbar_item>
      </.navbar>
    </:nav>

    <:actions>
      <.button variant="ghost">Sign in</.button>
      <.button>Get started</.button>
    </:actions>
    """
    |> String.trim()
  end
end
