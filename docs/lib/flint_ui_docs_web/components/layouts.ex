defmodule FlintUIDocsWeb.Layouts do
  @moduledoc """
  Layouts and shared shell for the FlintUI docs site.
  """
  use FlintUIDocsWeb, :html

  alias FlintUIDocsWeb.Components

  # Embed all files in layouts/* within this module.
  embed_templates("layouts/*")

  @doc """
  Renders the docs shell: header, section bar, sidebar, and content area.

  ## Examples

      <Layouts.app flash={@flash} active={@active}>
        <h1>Content</h1>
      </Layouts.app>
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :active, :atom, default: nil, doc: "the active component, highlighted in the sidebar"
  attr :section, :atom, default: nil, doc: "the active top-level documentation section"
  attr :page, :atom, default: nil, doc: "the active page id, highlighted in the sidebar"

  attr :wide, :boolean,
    default: false,
    doc: "hides the on-this-page rail so the content can use the extra width"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://hexdocs.pm/phoenix/scopes.html)"

  slot :inner_block, required: true

  def app(assigns) do
    assigns =
      assigns
      |> assign(:sections, FlintUIDocsWeb.Nav.sections())
      |> assign(:breadcrumbs, breadcrumb_trail(assigns))

    ~H"""
    <div class="bg-default text-default antialiased">
      <%!-- One provider per document, mounted with the shared layout. --%>
      <FlintUI.sound_provider enabled={false} theme="default" />

      <Components.shell
        id="docs-shell"
        layout="page"
        collapse="lg"
        surface="transparent"
        sidebar_surface="transparent"
        aside_surface="transparent"
        dividers={false}
        sidebar_label="Documentation"
        close_label="Close documentation navigation"
        aside_label="On this page"
        class="docs-shell"
      >
        <:header class="sticky top-0 z-20">
          <.site_header sections={@sections} section={@section} page={@page} />
        </:header>

        <:sidebar :if={@section}>
          <.sidebar
            active={@active}
            page={@page}
            section={FlintUIDocsWeb.Nav.get!(@section)}
          />
        </:sidebar>

        <:aside :if={@section && !@wide} class="hidden xl:block">
          <.toc />
        </:aside>

        <div class="min-w-0 docs-content">
          <Components.breadcrumbs :if={@breadcrumbs != []} class="mb-4">
            <Components.breadcrumbs_item
              :for={{crumb, index} <- Enum.with_index(@breadcrumbs)}
              navigate={if index < length(@breadcrumbs) - 1, do: crumb.path}
              current={index == length(@breadcrumbs) - 1}
            >
              {crumb.label}
            </Components.breadcrumbs_item>
          </Components.breadcrumbs>
          {render_slot(@inner_block)}
        </div>
      </Components.shell>

      <.flash_group flash={@flash} />
    </div>
    """
  end

  defp breadcrumb_trail(%{section: nil}), do: []
  defp breadcrumb_trail(%{section: :components, active: nil}), do: []

  defp breadcrumb_trail(%{section: :components, active: active}) do
    FlintUIDocsWeb.Nav.breadcrumbs(:components, active)
  end

  defp breadcrumb_trail(%{section: section, page: page}) do
    FlintUIDocsWeb.Nav.breadcrumbs(section, page)
  end

  @doc """
  Renders the sticky docs header: the brand bar and the section switcher.
  """

  attr :sections, :list, required: true, doc: "the sections from `FlintUIDocsWeb.Nav.sections/0`"
  attr :section, :atom, default: nil, doc: "the active section id"
  attr :page, :atom, default: nil, doc: "the active page id"

  def site_header(assigns) do
    ~H"""
    <div class="border-b border-default bg-default/85 backdrop-blur">
      <header>
        <div class="mx-auto grid h-14 max-w-360 grid-cols-[1fr_auto_1fr] items-center gap-2 px-4 sm:gap-4 sm:px-6 lg:px-8">
          <div class="flex items-center gap-1 justify-self-start">
            <Components.button
              :if={@section}
              variant="ghost"
              size="xs"
              square
              icon="lucide-menu"
              class="lg:hidden"
              data-drawer-toggle="docs-shell-sidebar"
              aria-label="Open documentation navigation"
            />
            <.link navigate={~p"/"} class="flex items-center gap-2">
              <span class="grid size-6 place-items-center rounded-md bg-inverted text-xs font-bold text-inverted">
                F
              </span>
              <span class="font-semibold tracking-tight">FlintUI</span>
            </.link>
          </div>

          <Components.navbar
            id="docs-primary-nav"
            label="Primary"
          >
            <Components.navbar_item navigate={~p"/themes"} active={@page == :themes}>
              Themes
            </Components.navbar_item>
          </Components.navbar>

          <div class="flex items-center gap-1 justify-self-end">
            <Components.button
              variant="ghost"
              size="sm"
              aria-label="FlintUI on GitHub"
              href="https://github.com/greven/flint_ui"
              target="_blank"
              rel="noopener"
            >
              <span class="hidden sm:inline">GitHub</span>
              <Components.icon name="lucide-arrow-up-right" />
            </Components.button>
            <.theme_toggle />
          </div>
        </div>

        <.section_nav sections={@sections} section={@section} />
      </header>
    </div>
    """
  end

  @doc """
  Renders the section switcher shown beneath the brand bar.
  """
  attr :sections, :list, required: true, doc: "the sections from `FlintUIDocsWeb.Nav.sections/0`"
  attr :section, :atom, default: nil, doc: "the active section id"

  def section_nav(assigns) do
    ~H"""
    <div class="border-t border-default">
      <div class="mx-auto max-w-360 px-4 sm:px-6 lg:px-8">
        <Components.navbar
          id="docs-section-nav"
          variant="outlined"
          size="lg"
          label="Documentation sections"
          class="docs-section-nav"
        >
          <Components.navbar_item
            :for={section <- @sections}
            id={section_dom_id(section.id)}
            navigate={FlintUIDocsWeb.Nav.first_page_path(section)}
            active={@section == section.id}
          >
            {section.label}
          </Components.navbar_item>
        </Components.navbar>
      </div>
    </div>
    """
  end

  defp section_dom_id(id) do
    "section-" <> (id |> Atom.to_string() |> String.replace("_", "-"))
  end

  defp navigation_id(id) do
    "nav-" <> (id |> Atom.to_string() |> String.replace("_", "-"))
  end

  @doc false

  attr :active, :atom, default: nil
  attr :page, :atom, default: nil
  attr :section, :map, required: true

  def sidebar(assigns) do
    ~H"""
    <div :for={group <- @section.groups} class="mb-6 last:mb-0">
      <div class="flex items-center gap-2.5 text-default">
        <.icon name={group.icon} class="size-4 text-muted" />
        <p class="text-xs font-semibold tracking-wider uppercase">
          {group.label}
        </p>
      </div>
      <nav class="mt-2 ml-2 mr-2 flex flex-col gap-px border-l border-default">
        <.sidebar_page
          :for={item <- group.pages}
          item={item}
          active={@active}
          page={@page}
        />
      </nav>
    </div>
    """
  end

  attr :item, :map, required: true
  attr :active, :atom, default: nil
  attr :page, :atom, default: nil
  attr :depth, :integer, default: 0

  defp sidebar_page(%{item: item} = assigns) do
    case Map.get(item, :children, []) do
      [] -> sidebar_link(assigns)
      children -> sidebar_group(assign(assigns, :children, children))
    end
  end

  defp sidebar_link(assigns) do
    assigns = assign(assigns, :current?, page_active?(assigns.item, assigns.active, assigns.page))

    ~H"""
    <.link
      navigate={@item.path}
      aria-current={if @current?, do: "page", else: nil}
      data-nav-depth={@depth}
      class={[
        "group -ml-px pr-2 pl-1.5 border-l transition-colors hover:text-default",
        sidebar_item_class(@current?)
      ]}
    >
      <div class={[
        "flex items-center gap-2 px-2 py-1.5 font-medium text-sm capitalize rounded-md group-hover:bg-foreground/5",
        @depth > 0 && "ml-0.5"
      ]}>
        <.icon
          :if={@depth > 0}
          name="lucide-corner-down-right"
          class="size-3 shrink-0 text-muted"
        />
        <span class="truncate">{@item.label}</span>
      </div>
    </.link>
    """
  end

  defp sidebar_group(assigns) do
    assigns =
      assigns
      |> assign(:current?, page_active?(assigns.item, assigns.active, assigns.page))
      |> assign(:open?, group_open?(assigns.item, assigns.active, assigns.page))
      |> assign(:group_id, navigation_id(assigns.item.id))
      |> assign(:panel_id, navigation_id(assigns.item.id) <> "-subpages")

    ~H"""
    <div
      id={@group_id}
      data-nav-group
      data-nav-open={to_string(@open?)}
      phx-hook=".NavGroup"
    >
      <div
        data-nav-row
        class={[
          "-ml-px flex border-l pr-2 pl-1.5 transition-colors hover:text-default",
          sidebar_item_class(@current?)
        ]}
      >
        <div class="flex w-full min-w-0 items-center gap-2 rounded-md py-1 pl-2 pr-1 text-sm font-medium hover:bg-foreground/5">
          <.link
            navigate={@item.path}
            aria-current={if @current?, do: "page", else: nil}
            data-nav-depth={@depth}
            class="min-w-0 flex-1 truncate capitalize"
          >
            {@item.label}
          </.link>
          <button
            type="button"
            data-nav-toggle
            aria-controls={@panel_id}
            aria-expanded={to_string(@open?)}
            aria-label={"Toggle #{@item.label} subpages"}
            class="grid size-6 shrink-0 place-items-center rounded text-muted transition-colors hover:text-default focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-strong"
          >
            <.icon name="lucide-chevron-right" class="size-3.5" />
          </button>
        </div>
      </div>

      <div id={@panel_id} data-nav-panel class="flex flex-col gap-px">
        <.sidebar_page
          :for={child <- @children}
          item={child}
          active={@active}
          page={@page}
          depth={@depth + 1}
        />
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".NavGroup">
        export default {
          mounted() {
            this.button = this.el.querySelector(":scope > [data-nav-row] [data-nav-toggle]")
            this.button.addEventListener("click", () => this.setOpen(this.el.dataset.navOpen !== "true"))
          },

          setOpen(open) {
            this.el.dataset.navOpen = open ? "true" : "false"
            this.button.setAttribute("aria-expanded", String(open))
          },
        }
      </script>
    </div>
    """
  end

  # A group opens on its own page and on any of its descendants, so the reader
  # can see where they are after a live redirect.
  defp group_open?(item, active, page) do
    page_active?(item, active, page) or
      item
      |> Map.get(:children, [])
      |> Enum.any?(&group_open?(&1, active, page))
  end

  defp page_active?(%{name: name}, active, _page) when not is_nil(name), do: active == name
  defp page_active?(item, _active, page), do: page == item.id

  defp sidebar_item_class(true),
    do: "border-inverted text-default"

  defp sidebar_item_class(false), do: "border-transparent text-muted"

  @doc """
  Renders the "On this page" outline for the current page's sections.

  The list is built in the browser from the `[data-toc]` headings rendered by
  `DocsComponents.section/1` and `DocsComponents.subsection/1`.
  Scanning the rendered page keeps the outline in step with the Styled/Base/CSS
  tabs without duplicating each page's section structure here.
  """

  attr :title, :string, default: "On this page"

  def toc(assigns) do
    ~H"""
    <div id="on-this-page">
      <div class="-ml-1 flex items-center gap-2.5 text-default">
        <.icon name="lucide-menu" class="size-4 text-current/50" />
        <p class="text-xs font-semibold tracking-wider uppercase">{@title}</p>
      </div>

      <nav
        id="on-this-page-nav"
        phx-hook=".OnThisPage"
        phx-update="ignore"
        aria-label="On this page"
        class="relative mt-6"
      >
        <ol
          data-toc-list
          class="flex flex-col gap-1.5 border-l border-default text-sm"
        >
        </ol>
      </nav>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".OnThisPage">
        export default {
          mounted() {
            this.main = document.querySelector("main")
            this.list = this.el.querySelector("[data-toc-list]")
            this.items = []
            this.active = null
            this.clicked = null
            this.clickedTimer = null
            this.scrollFrame = null
            this.buildFrame = null

            this.onScroll = () => this.scheduleActive()
            this.onClick = (event) => {
              const link = event.target.closest("[data-toc-link]")
              if (!link) return
              const item = this.items.find((entry) => entry.link === link)
              if (!item) return

              this.clicked = item
              this.setActive(item)
              clearTimeout(this.clickedTimer)
              this.clickedTimer = setTimeout(() => {
                this.clicked = null
              }, 800)
            }

            window.addEventListener("scroll", this.onScroll, {passive: true})
            window.addEventListener("resize", this.onScroll, {passive: true})
            this.list.addEventListener("click", this.onClick)

            this.observer = new MutationObserver(() => this.scheduleBuild())
            if (this.main) this.observer.observe(this.main, {childList: true, subtree: true})

            this.build()
          },

          updated() {
            this.scheduleBuild()
          },

          destroyed() {
            window.removeEventListener("scroll", this.onScroll)
            window.removeEventListener("resize", this.onScroll)
            this.list.removeEventListener("click", this.onClick)
            this.observer?.disconnect()
            clearTimeout(this.clickedTimer)
            if (this.scrollFrame) cancelAnimationFrame(this.scrollFrame)
            if (this.buildFrame) cancelAnimationFrame(this.buildFrame)
          },

          scheduleActive() {
            if (this.scrollFrame) return
            this.scrollFrame = requestAnimationFrame(() => {
              this.scrollFrame = null
              this.updateActive()
            })
          },

          scheduleBuild() {
            if (this.buildFrame) cancelAnimationFrame(this.buildFrame)
            this.buildFrame = requestAnimationFrame(() => {
              this.buildFrame = null
              this.build()
            })
          },

          build() {
            if (!this.main || !this.list) return

            const entries = this.entries()
            const signature = entries
              .map((entry) => `${entry.level}:${entry.id}:${entry.label}`)
              .join("|")

            if (signature === this.signature) return

            this.signature = signature
            this.items = []
            this.list.replaceChildren()
            this.active = null

            let currentSection = null

            for (const entry of entries) {
              const item = document.createElement("li")
              const link = this.link(entry)
              item.appendChild(link)

              if (entry.level === 2) {
                this.list.appendChild(item)
                currentSection = item
              } else if (currentSection) {
                let sublist = currentSection.querySelector(":scope > [data-toc-sublist]")

                if (!sublist) {
                  sublist = document.createElement("ol")
                  sublist.dataset.tocSublist = ""
                  sublist.className = "flex flex-col gap-1"
                  currentSection.appendChild(sublist)
                }

                sublist.appendChild(item)
              } else {
                this.list.appendChild(item)
              }

              this.items.push({element: entry.element, link, level: entry.level})
            }

            this.updateActive()
          },

          entries() {
            if (!this.main) return []

            const seen = new Set()
            const entries = []

            for (const heading of this.main.querySelectorAll("[data-toc]")) {
              const target = heading.closest("[id]")
              if (!target || target === this.main || !this.main.contains(target)) continue
              if (!target.id || seen.has(target.id)) continue

              const label = (heading.textContent || "").trim()
              if (!label) continue

              seen.add(target.id)
              entries.push({
                id: target.id,
                label,
                level: heading.dataset.toc === "section" ? 2 : 3,
                element: target,
              })
            }

            return entries
          },

          link(entry) {
            const link = document.createElement("a")
            link.href = `#${entry.id}`
            link.dataset.tocLink = ""
            link.textContent = entry.label
            link.className = [
              "-ml-px block border-l py-1 pr-2 transition-colors",
              entry.level === 2 ? "pl-3" : "pl-7 text-[13px]",
              "border-transparent hover:text-default",
            ].join(" ")

            return link
          },

          updateActive() {
            if (this.items.length === 0 || this.clicked) return

            const threshold = 120
            let current = this.items[0]

            for (const item of this.items) {
              if (item.element.getBoundingClientRect().top <= threshold) current = item
              else break
            }

            const atBottom =
              window.innerHeight + window.scrollY >=
              document.documentElement.scrollHeight - 2
            if (atBottom) current = this.items[this.items.length - 1]

            this.setActive(current)
          },

          setActive(item) {
            if (!item) return

            if (this.active !== item) {
              const active = ["border-inverted", "text-default", "font-medium"]
              const inactive = (entry) =>
                entry.level === 2
                  ? ["border-transparent", "text-toned"]
                  : ["border-transparent", "text-muted"]

              for (const entry of this.items) {
                if (entry === item) {
                  entry.link.classList.remove(...inactive(entry))
                  entry.link.classList.add(...active)
                  entry.link.setAttribute("aria-current", "location")
                } else {
                  entry.link.classList.remove(...active)
                  entry.link.classList.add(...inactive(entry))
                  entry.link.removeAttribute("aria-current")
                }
              }

              this.active = item
            }
          },
        }
      </script>
    </div>
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("We can't find the internet")}
        phx-disconnected={show(".phx-client-error #client-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="lucide-refresh-cw" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Something went wrong!")}
        phx-disconnected={show(".phx-server-error #server-error") |> JS.remove_attribute("hidden")}
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Attempting to reconnect")}
        <.icon name="lucide-refresh-cw" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Provides a light/dark/system scheme toggle.

  The selected scheme is applied by the inline script in root.html.heex, which
  listens for the `phx:set-scheme` event and reflects it onto `data-color-scheme`.
  """
  def theme_toggle(assigns) do
    ~H"""
    <div class="flex items-center gap-0.5">
      <Components.button
        :for={
          {scheme, icon} <- [
            {"system", "lucide-monitor"},
            {"light", "lucide-sun"},
            {"dark", "lucide-moon"}
          ]
        }
        type="button"
        variant="ghost"
        size="xs"
        square
        phx-click={JS.dispatch("phx:set-scheme")}
        data-phx-scheme={scheme}
        aria-label={"Use #{scheme} scheme"}
        icon={icon}
      />
    </div>
    """
  end

  @doc """
  Provides a theme preset picker.

  Selecting a preset dispatches `phx:set-preset`, which the inline script in
  root.html.heex reflects onto `data-theme`.
  """
  attr :themes, :list, required: true
  attr :class, :any, default: nil

  def theme_preset_picker(assigns) do
    ~H"""
    <div class={["flex flex-wrap gap-1.5", @class]}>
      <Components.button
        :for={preset <- @themes}
        type="button"
        variant="surface"
        size="xs"
        pill
        phx-click={JS.dispatch("phx:set-preset")}
        data-phx-preset={preset}
      >
        {preset}
      </Components.button>
    </div>
    """
  end

  @doc """
  Provides a palette picker.

  Selecting a palette dispatches `phx:set-palette`, which the inline script in
  root.html.heex reflects onto `data-palette`.
  """
  attr :palettes, :list, required: true
  attr :class, :any, default: nil

  def palette_picker(assigns) do
    ~H"""
    <div class={["flex flex-wrap gap-1.5", @class]}>
      <Components.button
        :for={palette <- @palettes}
        type="button"
        variant="surface"
        size="xs"
        pill
        phx-click={JS.dispatch("phx:set-palette")}
        data-phx-palette={palette}
      >
        {palette}
      </Components.button>
    </div>
    """
  end
end
