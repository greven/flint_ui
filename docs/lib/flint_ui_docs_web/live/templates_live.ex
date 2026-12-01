defmodule FlintUIDocsWeb.TemplatesLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  import FlintUIDocsWeb.Markdown, only: [prose: 1]
  import FlintUIDocsWeb.Preview, only: [preview: 1]

  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.DocsComponents
  alias FlintUIDocsWeb.PreviewState
  alias FlintUIDocsWeb.Templates

  @impl true
  def mount(_params, _session, socket) do
    socket = assign(socket, templates: Templates.all(), template: nil, template_codes: [])
    {:ok, PreviewState.init(socket)}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    case socket.assigns.live_action do
      :index ->
        {:noreply, assign(socket, template: nil, page_title: "Templates")}

      :blocks ->
        {:noreply, assign(socket, template: nil, page_title: "Blocks")}

      :show ->
        case Templates.get(params["name"]) do
          nil ->
            {:noreply, push_navigate(socket, to: ~p"/templates")}

          template ->
            {:noreply,
             assign(socket,
               template: template,
               template_codes: Templates.code_flavors(template),
               page_title: template.title
             )}
        end
    end
  end

  @impl true
  def handle_event(event, params, socket), do: PreviewState.handle(event, params, socket)

  @impl true
  def render(%{live_action: :index} = assigns) do
    ~H"""
    <Layouts.app flash={@flash} section={:templates} wide>
      <div class="max-w-6xl">
        <DocsComponents.docs_page_header
          title="Templates"
          subtitle="Complete application layouts built with FlintUI components. Copy the markup and styles into your app, then make them yours."
          class="mb-12"
        >
          <:meta>
            <div class="flex flex-wrap items-center gap-2">
              <Components.badge variant="subtle" size="sm">Pro</Components.badge>
              <Components.badge variant="subtle" size="sm">Phoenix LiveView</Components.badge>
            </div>
          </:meta>
        </DocsComponents.docs_page_header>

        <section id="template-list" class="scroll-mt-28">
          <div class="grid gap-6 md:grid-cols-2">
            <Components.card
              :for={template <- @templates}
              id={"template-card-#{template.name}"}
              navigate={~p"/templates/#{template.name}"}
              title_id={"template-card-#{template.name}-title"}
              spacing="md"
              class="group h-full"
            >
              <:title>{template.title}</:title>
              <:description>{template.description}</:description>
              <:header_actions>
                <Components.badge variant="subtle" size="sm">
                  {template.category}
                </Components.badge>
              </:header_actions>

              <div class="template-thumb" aria-hidden="true">
                <div class="template-thumb-sidebar">
                  <span class="template-thumb-brand"></span>
                  <span class="template-thumb-row"></span>
                  <span class="template-thumb-row" data-short></span>
                  <span class="template-thumb-row" data-short></span>
                  <span class="template-thumb-row" data-short></span>
                  <span class="template-thumb-row" data-short></span>
                </div>
                <div class="template-thumb-main">
                  <span class="template-thumb-header"></span>
                  <span class="template-thumb-canvas"></span>
                </div>
              </div>

              <span class="mt-4 flex items-center gap-2 text-sm font-medium text-muted group-hover:text-default">
                View template <Components.icon name="lucide-arrow-right" />
              </span>
            </Components.card>
          </div>
        </section>

        <DocsComponents.section title="How templates work" id="how-templates-work">
          <.prose content={
            ~s|Templates are complete page layouts, not components. They are built with the same generated components you use everywhere else in your app, so they follow your theme and you own the code. Copy the template markup and stylesheet into your app, swap in your routes, and replace the content placeholder with your own.|
          } />

          <div class="mt-4 grid gap-4 sm:grid-cols-3">
            <div>
              <p class="text-sm font-medium">Copy, don't install</p>
              <p class="mt-1 text-sm text-toned">
                Templates are source you own. There is no runtime dependency and no
                library stylesheet to override.
              </p>
            </div>
            <div>
              <p class="text-sm font-medium">Same components</p>
              <p class="mt-1 text-sm text-toned">
                Every template uses the generated wrappers from
                <code class="docs-code font-mono">mix flint.add</code>
                and the shared <code class="docs-code font-mono">--fl-*</code>
                tokens.
              </p>
            </div>
            <div>
              <p class="text-sm font-medium">Responsive by default</p>
              <p class="mt-1 text-sm text-toned">
                App shells keep their sidebar on desktop and turn it into a drawer on
                small screens, with no extra layout code.
              </p>
            </div>
          </div>
        </DocsComponents.section>
      </div>
    </Layouts.app>
    """
  end

  def render(%{live_action: :blocks} = assigns) do
    ~H"""
    <Layouts.app flash={@flash} section={:templates} page={:blocks} wide>
      <div class="max-w-6xl">
        <DocsComponents.docs_page_header
          title="Blocks"
          subtitle="Small compositions that recur across application layouts. Copy a block into your template and wire it to your own data."
          class="mb-12"
        >
          <:meta>
            <div class="flex flex-wrap items-center gap-2">
              <Components.badge variant="subtle" size="sm">Pro</Components.badge>
              <Components.badge variant="subtle" size="sm">Composition</Components.badge>
            </div>
          </:meta>
        </DocsComponents.docs_page_header>

        <DocsComponents.section title="Workspace switcher" id="block-workspace-switcher">
          <.prose content={
            ~s|A dropdown trigger with the current workspace and a trailing chevron. The menu lists the other workspaces and a create action; swap the dropdown items for your router links.|
          } />

          <.preview id="block-workspace-switcher-preview" code={workspace_switcher_code()} flush>
            <div class="fl-w-full fl-max-w-sm fl-p-lg">
              <Components.dropdown placement="bottom" align="start">
                <:trigger :let={attrs}>
                  <Components.button
                    {attrs}
                    variant="surface"
                    size="md"
                    wide
                    justify="between"
                    class="fl-px-sm"
                  >
                    <:leading>
                      <span class="fl-flex fl-items-center fl-gap-sm">
                        <span
                          class="fl-flex fl-items-center fl-justify-center fl-rounded-sm fl-bg-inverted fl-text-inverted fl-text-xs fl-font-semibold"
                          style="inline-size: 1.25rem; block-size: 1.25rem"
                        >
                          B
                        </span>
                        <span class="fl-font-medium">BoxInc</span>
                      </span>
                    </:leading>
                    <:trailing>
                      <Components.icon name="lucide-chevrons-up-down" />
                    </:trailing>
                  </Components.button>
                </:trigger>

                <Components.dropdown_header>Workspaces</Components.dropdown_header>
                <Components.dropdown_item icon="lucide-check">BoxInc</Components.dropdown_item>
                <Components.dropdown_item icon="lucide-plus">
                  Create workspace
                </Components.dropdown_item>
              </Components.dropdown>
            </div>
          </.preview>
        </DocsComponents.section>

        <DocsComponents.section title="User menu" id="block-user-menu">
          <.prose content={
            ~s|An avatar, a name, and a supporting line, wrapped in a dropdown trigger. The same block works in a page header or a sidebar footer; set the dropdown placement to `top` when it sits at the bottom of the viewport.|
          } />

          <.preview id="block-user-menu-preview" code={user_menu_code()} flush>
            <div class="fl-w-full fl-max-w-xs fl-p-lg">
              <Components.dropdown placement="bottom" align="end">
                <:trigger :let={attrs}>
                  <Components.button
                    {attrs}
                    variant="ghost"
                    size="lg"
                    wide
                    justify="between"
                    class="fl-h-auto fl-px-sm fl-py-sm"
                  >
                    <:leading>
                      <span class="fl-flex fl-items-center fl-gap-sm">
                        <Components.avatar
                          text="AL"
                          alt=""
                          size="xs"
                          shape="square"
                          radius="sm"
                        />
                        <span class="fl-stack fl-gap-0 fl-text-start">
                          <span class="fl-text-sm fl-font-medium">Ada Lovelace</span>
                          <span class="fl-text-xs fl-text-muted">ada@lovelace.io</span>
                        </span>
                      </span>
                    </:leading>
                    <:trailing>
                      <Components.icon name="lucide-chevrons-up-down" />
                    </:trailing>
                  </Components.button>
                </:trigger>

                <Components.dropdown_header>Account</Components.dropdown_header>
                <Components.dropdown_item icon="lucide-user">Profile</Components.dropdown_item>
                <Components.dropdown_item icon="lucide-settings">Settings</Components.dropdown_item>
                <Components.dropdown_separator />
                <Components.dropdown_item icon="lucide-log-out">Sign out</Components.dropdown_item>
              </Components.dropdown>
            </div>
          </.preview>
        </DocsComponents.section>

        <DocsComponents.section title="Empty state" id="block-empty-state">
          <.prose content={
            ~s|A dashed-surface call to action for an empty collection. The dashed border and tinted fill are plain `fl-*` utilities, so the block adapts to the active theme.|
          } />

          <.preview id="block-empty-state-preview" code={empty_state_code()}>
            <div class="fl-w-full fl-max-w-md fl-flex fl-flex-col fl-items-center fl-text-center fl-gap-sm fl-rounded-md fl-border fl-border-dashed fl-border-strong fl-bg-subtle fl-p-2xl">
              <span class="fl-flex fl-size-2xl fl-items-center fl-justify-center fl-rounded-full fl-bg-strong">
                <Components.icon name="lucide-folder-plus" />
              </span>
              <p class="fl-font-semibold">No projects yet</p>
              <p class="fl-text-sm fl-text-toned">
                Create your first project to start tracking work.
              </p>
              <Components.button size="sm" icon="lucide-plus">New project</Components.button>
            </div>
          </.preview>
        </DocsComponents.section>
      </div>
    </Layouts.app>
    """
  end

  def render(%{live_action: :show} = assigns) do
    ~H"""
    <Layouts.app flash={@flash} section={:templates} page={@template.id} wide>
      <div class="max-w-6xl">
        <DocsComponents.docs_page_header
          title={@template.title}
          subtitle={@template.description}
          class="mb-10"
        >
          <:meta>
            <div class="flex flex-wrap items-center gap-2">
              <Components.badge variant="subtle" size="sm">Pro</Components.badge>
              <Components.badge variant="subtle" size="sm">{@template.category}</Components.badge>
              <Components.badge
                :for={tag <- @template.tags}
                variant="subtle"
                color="neutral"
                size="sm"
              >
                {tag}
              </Components.badge>
            </div>
          </:meta>
          <:actions>
            <div class="flex flex-wrap items-center gap-2">
              <div
                id="template-preview-expand"
                data-preview-expand={Templates.preview_id(@template)}
                phx-hook=".TemplatePreviewExpand"
                class="contents"
              >
                <Components.button
                  type="button"
                  variant="surface"
                  size="sm"
                  icon="lucide-maximize"
                >
                  Full preview
                </Components.button>
              </div>
              <Components.button
                href={"##{Templates.code_id(@template)}"}
                variant="surface"
                size="sm"
                icon="lucide-code-xml"
              >
                Get the code
              </Components.button>
            </div>
          </:actions>
        </DocsComponents.docs_page_header>

        <.preview
          id={Templates.preview_id(@template)}
          chrome
          fullscreen
          resizable
          inert_links
          canvas_class="template-stage"
        >
          <div class="td-preview">
            {Templates.render(@template)}
          </div>
        </.preview>

        <script :type={Phoenix.LiveView.ColocatedHook} name=".TemplatePreviewExpand">
          export default {
            mounted() {
              this.onClick = () => {
                const preview = document.getElementById(this.el.dataset.previewExpand)
                preview?.querySelector("[data-preview-fullscreen-enter]")?.click()
              }

              this.el.addEventListener("click", this.onClick)
            },

            destroyed() {
              this.el.removeEventListener("click", this.onClick)
            }
          }
        </script>

        <DocsComponents.section title="About this template" id="template-about">
          <p class="mt-4 max-w-3xl text-toned">{@template.summary}</p>
          <DocsComponents.features features={@template.features} />
        </DocsComponents.section>

        <DocsComponents.section title="Build this template" id="template-setup">
          <.prose content={
            ~s|Generate the components the template uses. Wrap the markup in a function component that imports your generated components (`import MyAppWeb.Components`), then copy the stylesheet next to it.|
          } />

          <DocsComponents.code_block code={Templates.install_command(@template)} lang={:shell} />

          <.prose content={
            ~s|Import the template stylesheet after FlintUI's theme. Adjust the paths to where you generated them:|
          } />

          <DocsComponents.code_block code={Templates.css_import(@template)} lang={:css} />

          <.prose content={
            ~s|Keep the `data-template="#{@template.name}"` attribute on the shell: every rule in the stylesheet is scoped by it. Replace the placeholder content with your own and point the navigation links at your routes.|
          } />
        </DocsComponents.section>

        <DocsComponents.section title="Code" id={Templates.code_id(@template)}>
          <.prose content={
            ~s|The template source is the same markup and CSS used in the preview. The links in the preview are inert so the demo stays on this page; replace them when you copy the template.|
          } />

          <.preview
            id={Templates.code_preview_id(@template)}
            code_only
            codes={@template_codes}
            state={Map.get(@previews, Templates.code_preview_id(@template), %{})}
          />
        </DocsComponents.section>
      </div>
    </Layouts.app>
    """
  end

  defp workspace_switcher_code do
    """
    <.dropdown placement="bottom" align="start">
      <:trigger :let={attrs}>
        <.button {attrs} variant="surface" wide justify="between" class="fl-px-sm">
          <:leading>
            <span class="fl-flex fl-items-center fl-gap-sm">
              <span
                class="fl-flex fl-items-center fl-justify-center fl-rounded-sm fl-bg-inverted fl-text-inverted fl-text-xs fl-font-semibold"
                style="inline-size: 1.25rem; block-size: 1.25rem"
              >
                B
              </span>
              <span>BoxInc</span>
            </span>
          </:leading>
          <:trailing><.icon name="lucide-chevrons-up-down" /></:trailing>
        </.button>
      </:trigger>

      <.dropdown_header>Workspaces</.dropdown_header>
      <.dropdown_item icon="lucide-check">BoxInc</.dropdown_item>
      <.dropdown_item icon="lucide-plus">Create workspace</.dropdown_item>
    </.dropdown>
    """
    |> String.trim()
  end

  defp user_menu_code do
    """
    <.dropdown placement="bottom" align="end">
      <:trigger :let={attrs}>
        <.button {attrs} variant="ghost" size="lg" wide justify="between" class="fl-h-auto fl-px-sm fl-py-sm">
          <:leading>
            <span class="fl-flex fl-items-center fl-gap-sm">
              <.avatar text="AL" alt="" size="xs" shape="square" radius="sm" />
              <span class="fl-stack fl-gap-0 fl-text-start">
                <span class="fl-text-sm fl-font-medium">Ada Lovelace</span>
                <span class="fl-text-xs fl-text-muted">ada@lovelace.io</span>
              </span>
            </span>
          </:leading>
          <:trailing><.icon name="lucide-chevrons-up-down" /></:trailing>
        </.button>
      </:trigger>

      <.dropdown_header>Account</.dropdown_header>
      <.dropdown_item icon="lucide-user">Profile</.dropdown_item>
      <.dropdown_item icon="lucide-settings">Settings</.dropdown_item>
      <.dropdown_separator />
      <.dropdown_item icon="lucide-log-out">Sign out</.dropdown_item>
    </.dropdown>
    """
    |> String.trim()
  end

  defp empty_state_code do
    """
    <div class="fl-flex fl-flex-col fl-items-center fl-text-center fl-gap-sm fl-rounded-md fl-border fl-border-dashed fl-border-strong fl-bg-subtle fl-p-2xl">
      <span class="fl-flex fl-size-2xl fl-items-center fl-justify-center fl-rounded-full fl-bg-strong">
        <.icon name="lucide-folder-plus" />
      </span>
      <p class="fl-font-semibold">No projects yet</p>
      <p class="fl-text-sm fl-text-toned">Create your first project to start tracking work.</p>
      <.button size="sm" icon="lucide-plus">New project</.button>
    </div>
    """
    |> String.trim()
  end
end
