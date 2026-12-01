defmodule FlintUIDocsWeb.DocsComponents do
  @moduledoc """
  Presentational building blocks shared by the component docs pages.
  """

  use FlintUIDocsWeb, :html

  alias FlintUIDocsWeb.CodeBlock
  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Markdown
  alias FlintUIDocsWeb.Nav

  @doc """
  Renders the title and intro shared by every docs page.

  Keep page-level typography here instead of in each LiveView so guides and
  component pages start with the same heading scale and intro tone. Use the
  `:actions` slot for header actions, `:description` when the intro needs rich
  content, and `:meta` for badges or other metadata.
  """

  attr :title, :string, required: true
  attr :subtitle, :string, default: nil
  attr :class, :any, default: nil

  slot :actions, doc: "Actions rendered opposite the title."
  slot :description, doc: "Rich intro content used instead of `subtitle`."
  slot :meta, doc: "Badges or metadata rendered below the intro."

  def docs_page_header(assigns) do
    assigns = assign(assigns, :meta?, assigns.description != [] or assigns.meta != [])

    ~H"""
    <Components.page_header
      title={@title}
      description={@subtitle}
      sticky={false}
      surface="transparent"
      outline={false}
      align="start"
      class={["docs-page-header", @class]}
    >
      <:actions :if={@actions != []}>
        {render_slot(@actions)}
      </:actions>

      <:meta :if={@meta?}>
        <div :if={@description != []} class="docs-page-header-intro">
          {render_slot(@description)}
        </div>
        {render_slot(@meta)}
      </:meta>
    </Components.page_header>
    """
  end

  @doc false

  attr :title, :string, required: true
  attr :subtitle, :string, default: nil
  attr :meta, :map, required: true
  attr :links, :list, default: []

  def component_header(assigns) do
    ~H"""
    <.docs_page_header title={@title} subtitle={@subtitle} class="mb-16">
      <:actions :if={@links != []}>
        <div class="flex flex-wrap items-center gap-2">
          <Components.button
            :for={link <- @links}
            href={link.href}
            target="_blank"
            rel="noopener"
            variant="surface"
            size="sm"
            icon={link[:icon]}
          >
            {link.label}
          </Components.button>
        </div>
      </:actions>

      <:meta>
        <div class="flex flex-wrap gap-2">
          <.status_badge status={@meta.status} />
          <Components.badge
            variant="subtle"
            color="neutral"
            size="sm"
            icon={Nav.type_icon(@meta.type)}
            class="capitalize"
          >
            {to_string(@meta.type)}
          </Components.badge>
          <Components.badge
            variant="subtle"
            color="neutral"
            size="sm"
            icon="lucide-calendar-days"
          >
            Since {@meta.since}
          </Components.badge>
        </div>
      </:meta>
    </.docs_page_header>
    """
  end

  @doc false

  attr :features, :list, required: true

  def features(assigns) do
    ~H"""
    <ul :if={@features != []} class="mt-4 space-y-3">
      <li :for={feature <- @features} class="flex gap-3">
        <FlintUI.icon
          name="lucide-check"
          class="mt-0.5 size-4 shrink-0 text-emerald-600 dark:text-emerald-400"
        />
        <div>
          <p :if={feature_title(feature)} class="text-sm font-medium">{feature_title(feature)}</p>
          <p :if={feature_body(feature)} class="text-sm text-toned">
            {feature_body(feature)}
          </p>
        </div>
      </li>
    </ul>
    """
  end

  defp feature_title(feature) when is_binary(feature), do: nil
  defp feature_title(feature), do: Map.get(feature, :title)
  defp feature_body(feature) when is_binary(feature), do: feature
  defp feature_body(feature), do: Map.get(feature, :body)

  @doc false

  attr :snippets, :list, required: true

  def snippets(assigns) do
    ~H"""
    <div :if={@snippets != []} class="mt-4 space-y-4">
      <div :for={snippet <- @snippets}>
        <p :if={snippet[:title]} class="text-sm font-medium">{snippet.title}</p>
        <Markdown.prose
          :if={snippet[:body]}
          content={snippet.body}
          class="mt-1 text-sm"
        />
        <.code_block code={snippet.code} lang={snippet[:lang] || :css} />
      </div>
    </div>
    """
  end

  @doc false

  attr :architecture, :list, required: true

  def architecture(assigns) do
    ~H"""
    <dl class="mt-4 space-y-3">
      <div :for={part <- @architecture} class="grid gap-1 sm:grid-cols-[10rem_1fr] sm:gap-4">
        <dt>
          <code class="rounded bg-strong px-1 py-0.5 font-mono text-xs text-default">
            {part.name}
          </code>
        </dt>
        <dd class="text-sm text-toned">{part.description}</dd>
      </div>
    </dl>
    """
  end

  @doc false

  attr :title, :string, required: true
  attr :id, :string, required: true

  def heading_anchor(assigns) do
    ~H"""
    <a
      href={"##{@id}"}
      aria-label={"Link to #{@title}"}
      class="inline-flex rounded-sm p-1 text-muted opacity-0 transition-opacity group-focus-within:opacity-100 group-hover:opacity-100 focus-visible:opacity-100 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-strong"
    >
      <.icon name="lucide-link" class="size-4" />
    </a>
    """
  end

  @doc false

  attr :id, :string, default: nil
  attr :class, :string, default: nil
  attr :title, :string, default: nil
  slot :inner_block, required: true

  # A titled section is the page section component: one named region with the
  # docs heading scale. `data-toc` sits on the region because the title is
  # rendered by the component; the on-this-page hook reads its title part.
  def section(%{title: title} = assigns) when is_binary(title) and title != "" do
    ~H"""
    <Components.page_section
      id={@id}
      title={@title}
      data-toc="section"
      justify="start"
      class={["docs-section group scroll-mt-28", @class || "mt-12"]}
    >
      <:actions :if={@id}>
        <.heading_anchor id={@id} title={@title} />
      </:actions>
      {render_slot(@inner_block)}
    </Components.page_section>
    """
  end

  # An unnamed group is not a region worth announcing, so it stays a plain
  # wrapper without a heading.
  def section(assigns) do
    ~H"""
    <section id={@id} class={[@class, "scroll-mt-28"]}>
      {render_slot(@inner_block)}
    </section>
    """
  end

  @doc false

  attr :id, :string, default: nil
  attr :title, :string, required: true
  slot :inner_block, required: true

  def subsection(assigns) do
    ~H"""
    <Components.page_section
      id={@id}
      title={@title}
      title_as="h3"
      data-toc="subsection"
      justify="start"
      class="docs-subsection group scroll-mt-28"
    >
      <:actions :if={@id}>
        <.heading_anchor id={@id} title={@title} />
      </:actions>
      {render_slot(@inner_block)}
    </Components.page_section>
    """
  end

  @doc """
  Renders one authored prose paragraph through the same renderer as Markdown
  content.

  Use this instead of a raw `<p class="text-sm">` in a guide. The paragraph then
  shares component-page body size, line height, link treatment, and inline code
  styling with `Markdown.prose`.
  """

  attr :as, :string, default: "p", doc: "The inner tag; keep the default for prose."
  attr :class, :string, default: nil, doc: "Spacing classes for the prose wrapper."
  slot :inner_block, required: true

  def content_paragraph(assigns) do
    ~H"""
    <Markdown.prose class={@class}>
      <.dynamic_tag tag_name={@as} class="text-toned">
        {render_slot(@inner_block)}
      </.dynamic_tag>
    </Markdown.prose>
    """
  end

  @doc false

  attr :code, :string, required: true
  attr :lang, :atom, default: :heex
  attr :collapsed, :boolean, default: false

  def code_block(assigns) do
    ~H"""
    <CodeBlock.code
      code={@code}
      lang={@lang}
      collapsed={@collapsed}
      class="mt-3"
    />
    """
  end

  @doc """
  A dashed, diagonally-hatched box that stands in for content in a preview.

  Pass `class` for sizing (e.g. `class="h-48"`) and an optional `:inner_block`
  for centered content. Set `border={false}` and/or `rounded={false}` when the
  surrounding layout already provides a frame, so the placeholder does not
  double it up.
  """

  attr :class, :any, default: nil
  attr :border, :boolean, default: true
  attr :rounded, :boolean, default: true
  slot :inner_block

  def content_placeholder(assigns) do
    ~H"""
    <div class={[
      "relative grid place-items-center text-sm text-muted",
      @rounded && "rounded-md",
      @border && "border border-dashed border-strong",
      "after:content-[] after:absolute after:rounded-md after:inset-px after:opacity-75 dark:after:opacity-50",
      "after:bg-[repeating-linear-gradient(45deg,var(--fl-color-border)_0,var(--fl-color-border)_1px,transparent_1px,transparent_8px)]",
      @class
    ]}>
      {render_slot(@inner_block)}
    </div>
    """
  end

  @doc false
  attr :layout, :atom, required: true, values: [:parts, :states, :three, :two]

  def reference_colgroup(assigns) do
    ~H"""
    <colgroup>
      <col :for={width <- reference_widths(@layout)} class={width} />
    </colgroup>
    """
  end

  defp reference_widths(:parts), do: ["w-[16%]", "w-[38%]", "w-[46%]"]
  defp reference_widths(:states), do: ["w-[20%]", "w-[34%]", "w-[46%]"]
  defp reference_widths(:three), do: ["w-[38%]", "w-[22%]", "w-[40%]"]
  defp reference_widths(:two), do: ["w-[60%]", "w-[40%]"]

  @doc false

  attr :rows, :list, required: true

  def attributes_table(assigns) do
    ~H"""
    <div class="mt-4 overflow-x-auto">
      <table class="w-full min-w-xl table-fixed text-left text-sm">
        <.reference_colgroup layout={:three} />
        <thead class="border-b border-default text-xs tracking-wider text-muted uppercase">
          <tr>
            <th class="py-3 pr-6 font-medium">Attr</th>
            <th class="py-3 pr-6 font-medium">Type</th>
            <th class="py-3 font-medium">Description</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-default">
          <tr :for={row <- @rows} class="align-top">
            <td class="py-4 pr-6 whitespace-nowrap">
              <code class={code_class()}>{row.name}</code>
              <.required_badge :if={row[:required]} />
            </td>
            <td class="py-4 pr-6 leading-6 text-toned">
              <.type_cell item={row} />
            </td>
            <td class="py-4 leading-6 text-toned">
              <.attribute_description
                doc={row[:doc]}
                values={row[:values] || []}
                number={row[:number] || false}
                default={row[:default]}
              />
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc false

  attr :slots, :list, required: true

  def slot_table(assigns) do
    ~H"""
    <div class="mt-4 overflow-x-auto">
      <table class="w-full min-w-xl table-fixed text-left text-sm">
        <.reference_colgroup layout={:two} />
        <thead class="border-b border-default text-xs tracking-wider text-muted uppercase">
          <tr>
            <th class="py-3 pr-6 font-medium">Slot</th>
            <th class="py-3 font-medium">Description</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-default">
          <tr :for={slot <- @slots} class="align-top">
            <td class="py-4 pr-6 whitespace-nowrap">
              <code class={code_class()}>{slot.name}</code>
              <.required_badge :if={slot.required} />
            </td>
            <td class="py-4 leading-6 text-toned">
              <p>{slot.doc}</p>
              <p :if={Map.get(slot, :attrs, []) != []} class="mt-1 text-xs text-muted">
                Attributes: {Enum.map_join(Map.get(slot, :attrs, []), ", ", & &1.name)}
              </p>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc false

  attr :components, :list, required: true

  def component_links(assigns) do
    ~H"""
    <ul class="mt-4 grid gap-2 sm:grid-cols-3">
      <li :for={component <- @components}>
        <.link
          navigate={component.path}
          class="group flex items-center justify-between gap-3 rounded-lg border border-default bg-surface px-3 py-2 text-sm font-medium transition-colors hover:border-strong hover:bg-subtle"
        >
          <span>{component.label}</span>
          <FlintUI.icon
            name="lucide-arrow-right"
            class="size-4 shrink-0 text-muted transition-colors group-hover:text-default"
          />
        </.link>
      </li>
    </ul>
    """
  end

  @doc false

  attr :events, :list, required: true

  def events_table(assigns) do
    ~H"""
    <div class="mt-4 overflow-x-auto">
      <table class="w-full min-w-xl table-fixed text-left text-sm">
        <.reference_colgroup layout={:two} />
        <thead class="border-b border-default text-xs tracking-wider text-muted uppercase">
          <tr>
            <th class="py-3 pr-6 font-medium">Event</th>
            <th class="py-3 font-medium">Description</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-default">
          <tr :for={event <- @events} class="align-top">
            <td class="py-4 pr-6 whitespace-nowrap">
              <code class={code_class()}>{event.name}</code>
              <.source_badge source={event.source} />
              <.required_badge :if={event.required} />
            </td>
            <td class="py-4 leading-6 text-toned">{event.doc}</td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc false

  attr :parts, :list, required: true
  attr :component_name, :string, required: true

  def parts_tables(assigns) do
    ~H"""
    <div :for={{part, part_attrs} <- @parts} data-part-key={part} class="mt-24 first:mt-4">
      <Components.badge
        class="font-mono text-lg leading-tight bg-sky-200/30 dark:bg-sky-100"
        variant="soft"
        size="xl"
      >
        <span class="font-sans font-normal text-default/80 dark:text-inverted/80">
          {@component_name}.<span class="font-medium text-neutral-950">{part}</span>
        </span>
      </Components.badge>

      <div class="mt-2 overflow-x-auto">
        <table class="w-full min-w-xl table-fixed text-left text-sm">
          <.reference_colgroup layout={:two} />
          <thead class="border-b border-default text-xs tracking-wider text-muted uppercase">
            <tr>
              <th class="py-3 pr-6 font-medium">Attribute</th>
              <th class="py-3 font-medium">Value</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-default">
            <tr :for={part_attr <- part_attrs} class="align-top">
              <td class="py-4 pr-6 leading-6">
                <code class={code_class()}>{part_attr_label(part_attr.name)}</code>
                <p :if={part_attr.description} class="mt-1 text-sm text-muted">
                  {part_attr.description}
                </p>
              </td>
              <td class="py-4 leading-6">
                <code class={code_value_class()}>{part_attr.value}</code>
              </td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
    """
  end

  defp part_attr_label("[" <> rest) do
    if String.starts_with?(rest, "data-") and String.ends_with?(rest, "]") do
      String.trim_trailing(rest, "]")
    else
      "[" <> rest
    end
  end

  defp part_attr_label(name), do: name

  @doc """
  Renders the interactive CSS parts reference.

  The demo above the table is the component itself, rendered inert so its own
  hover and focus states never fire. Hovering a row outlines the matching
  `data-part` in the demo; hovering a part in the demo highlights its row.
  `preview_id` scopes the client hook and must be unique on the page.
  """

  attr :id, :string, required: true
  attr :preview_id, :string, required: true
  attr :component, :string, required: true
  attr :parts, :list, required: true
  attr :preview, :any, default: nil

  def css_parts(assigns) do
    ~H"""
    <.section id={@id} title="CSS Parts">
      <Markdown.prose content="Every part carries a `data-part` hook. Hover a row to outline the part in the preview, or hover a part to find its row. The preview is inert, so the component's own hover and focus states stay off. The selectors target the styled layer; the headless base renders the same hooks." />

      <div
        id={@preview_id}
        data-css-parts
        data-parts-component={@component}
        phx-hook=".CssParts"
        class="mt-4"
      >
        <div
          data-parts-canvas
          class="relative grid min-h-56 place-items-center overflow-auto rounded-lg border border-default p-8"
        >
          <div data-parts-preview inert class="grid w-full place-items-center">
            <%= if @preview do %>
              {@preview}
            <% else %>
              <p class="text-sm text-muted">This component has no CSS parts preview.</p>
            <% end %>
          </div>

          <div
            data-parts-overlays
            aria-hidden="true"
            class="pointer-events-none absolute inset-0 z-20"
          >
          </div>

          <div
            data-parts-labels
            aria-hidden="true"
            class="pointer-events-none absolute inset-0 z-30"
          >
          </div>

          <div
            data-parts-overlay
            data-parts-overlay-template
            hidden
            aria-hidden="true"
            class="pointer-events-none absolute z-20"
          >
          </div>

          <span
            data-parts-overlay-label
            data-parts-overlay-label-template
            hidden
            aria-hidden="true"
            class="pointer-events-none absolute z-30 rounded px-1.5 py-0.5 font-mono text-[10px] font-semibold tracking-wide uppercase shadow-sm"
          ></span>
        </div>

        <div class="mt-4 overflow-x-auto">
          <table class="w-full min-w-xl table-fixed text-left text-sm">
            <.reference_colgroup layout={:parts} />
            <thead class="border-b border-default text-xs tracking-wider text-muted uppercase">
              <tr>
                <th class="py-3 pr-6 font-medium">Part</th>
                <th class="py-3 pr-6 font-medium">Description</th>
                <th class="py-3 font-medium">CSS selector</th>
              </tr>
            </thead>
            <tbody class="divide-y divide-default">
              <tr
                :for={part <- @parts}
                data-part-row
                data-part-name={part.hook}
                data-part-key={part.name}
                data-part-hook={part.hook}
                tabindex="0"
                class="align-top transition-colors focus-visible:bg-subtle focus-visible:outline-none"
              >
                <td class="py-4 pl-2.5 pr-6 whitespace-nowrap">
                  <code class={code_class()}>{part.hook}</code>
                </td>
                <td class="py-4 pr-6 leading-6 text-toned">{part.description}</td>
                <td class="py-4 leading-6">
                  <code class={code_value_class()}>{part.selector}</code>
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".CssParts">
        export default {
          mounted() {
            this.canvas = this.el.querySelector("[data-parts-canvas]")
            this.overlays = this.el.querySelector("[data-parts-overlays]")
            this.labels = this.el.querySelector("[data-parts-labels]")
            this.template = this.el.querySelector("[data-parts-overlay-template]")
            this.labelTemplate = this.el.querySelector("[data-parts-overlay-label-template]")
            this.rows = Array.from(this.el.querySelectorAll("[data-part-row]"))
            this.byHook = new Map()

            for (const row of this.rows) {
              this.byHook.set(row.dataset.partHook, row)
              // Parts may only get a box after their own hook runs (for example
              // an overlay thumb sized on mount), so measure before activating.
              row.addEventListener("mouseenter", () => {
                this.measure()
                this.activate(row.dataset.partHook)
              })
              row.addEventListener("focus", () => {
                this.measure()
                this.activate(row.dataset.partHook)
              })
              row.addEventListener("mouseleave", () => this.clear())
              row.addEventListener("blur", () => this.clear())
            }

            this.preview = this.el.querySelector("[data-parts-preview]")
            this.component = this.el.dataset.partsComponent
            this.activeHook = null
            this.boxes = []

            // The preview is inert and pointer-events:none, so pointer events
            // land on the canvas instead of the parts. Hit-test the measured
            // boxes rather than walking event targets, which would always be
            // the canvas.
            this.onMove = (event) => {
              const hook = this.hitTest(event.clientX, event.clientY)
              if (hook) this.activate(hook)
              else this.clear()
            }

            this.onKeydown = (event) => {
              if (event.key === "Escape") this.clear()
            }

            this.canvas.addEventListener("mousemove", this.onMove)
            this.canvas.addEventListener("pointerenter", () => this.measure())
            this.canvas.addEventListener("mouseleave", () => this.clear())
            this.el.addEventListener("keydown", this.onKeydown)

            this.measure = () => {
              const canvasRect = this.canvas.getBoundingClientRect()
              const baseTop = canvasRect.top + this.canvas.clientTop - this.canvas.scrollTop
              const baseLeft = canvasRect.left + this.canvas.clientLeft - this.canvas.scrollLeft

              this.boxes = []
              for (const element of this.canvas.querySelectorAll("[data-part]")) {
                const hook = element.dataset.part
                if (!hook || !this.byHook.has(hook)) continue

                const owner = element.closest("[data-element]")
                if (hook === "root" && owner && owner.dataset.element !== this.component) continue

                const rect = element.getBoundingClientRect()
                if (rect.width === 0 && rect.height === 0) continue

                this.boxes.push({
                  hook,
                  left: rect.left - baseLeft,
                  top: rect.top - baseTop,
                  width: rect.width,
                  height: rect.height,
                  area: rect.width * rect.height,
                  depth: this.depthOf(element)
                })
              }

              this.render()
            }

            this.resize = () => this.measure()
            window.addEventListener("resize", this.resize)
            this.observer = new ResizeObserver(this.resize)
            this.observer.observe(this.preview)
            this.measure()
          },

          destroyed() {
            window.removeEventListener("resize", this.resize)
            this.observer.disconnect()
          },

          hitTest(clientX, clientY) {
            const canvasRect = this.canvas.getBoundingClientRect()
            const x = clientX - canvasRect.left - this.canvas.clientLeft + this.canvas.scrollLeft
            const y = clientY - canvasRect.top - this.canvas.clientTop + this.canvas.scrollTop

            let best = null

            for (const box of this.boxes) {
              if (x < box.left || x > box.left + box.width) continue
              if (y < box.top || y > box.top + box.height) continue

              // Prefer the smallest part. A control that fills its wrapper (the
              // trigger inside the heading) has the same area, so break ties by
              // depth and pick the descendant.
              if (
                !best ||
                box.area < best.area ||
                (box.area === best.area && box.depth > best.depth)
              ) {
                best = box
              }
            }

            return best && best.hook
          },

          depthOf(element) {
            let depth = 0
            let node = element

            while (node && node !== this.canvas) {
              depth += 1
              node = node.parentElement
            }

            return depth
          },

          activate(hook) {
            if (hook === this.activeHook) return

            const row = this.byHook.get(hook)
            if (!row) return

            for (const active of this.rows) active.removeAttribute("data-active")
            row.setAttribute("data-active", "")

            this.activeHook = hook
            this.currentName = row.dataset.partName
            this.render()
          },

          render() {
            this.overlays.replaceChildren()
            this.labels.replaceChildren()
            if (!this.activeHook) return

            let labelled = false

            for (const data of this.boxes) {
              if (data.hook !== this.activeHook) continue

              const box = this.template.cloneNode(true)

              box.hidden = false
              box.style.top = data.top + "px"
              box.style.left = data.left + "px"
              box.style.width = data.width + "px"
              box.style.height = data.height + "px"

              this.overlays.appendChild(box)

              if (labelled) continue

              const label = this.labelTemplate.cloneNode(true)
              label.hidden = false
              label.textContent = this.currentName
              label.style.top = data.top - 8 + "px"
              label.style.left = data.left + 10 + "px"
              this.labels.appendChild(label)
              labelled = true
            }
          },

          clear() {
            if (!this.activeHook) return

            this.activeHook = null
            this.currentName = null
            this.overlays.replaceChildren()
            this.labels.replaceChildren()
            for (const row of this.rows) row.removeAttribute("data-active")
          }
        }
      </script>
    </.section>
    """
  end

  @doc false

  attr :css_vars, :list, required: true
  attr :show_default, :boolean, default: false

  def css_vars_table(assigns) do
    ~H"""
    <div class="mt-4 overflow-x-auto">
      <table class="w-full min-w-xl table-fixed text-left text-sm">
        <.reference_colgroup layout={if @show_default, do: :three, else: :two} />
        <thead class="border-b border-default text-xs tracking-wider text-muted uppercase">
          <tr>
            <th class="py-3 pr-6 font-medium">Variable</th>
            <th :if={@show_default} class="py-3 pr-6 font-medium">Default</th>
            <th class="py-3 font-medium">Description</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-default">
          <tr
            :for={css_var <- @css_vars}
            data-runtime={Map.get(css_var, :runtime, false)}
            class="align-top"
          >
            <td class="py-4 pr-6 whitespace-nowrap">
              <code class={code_class()}>{css_var.name}</code>
              <.runtime_badge :if={Map.get(css_var, :runtime, false)} />
            </td>
            <td :if={@show_default} class="py-4 pr-6 leading-6">
              <code class={code_value_class()}>{css_var_default(css_var)}</code>
            </td>
            <td class="py-4 leading-6 text-toned">
              {css_var_description(css_var)}
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc false

  def runtime_badge(assigns) do
    ~H"""
    <Components.badge
      class="ml-1.5"
      variant="outline"
      color="cyan"
      radius="sm"
      size="sm"
    >
      runtime
    </Components.badge>
    """
  end

  defp css_var_default(css_var) do
    case Map.get(css_var, :default) do
      nil -> "\u2014"
      default -> default
    end
  end

  defp css_var_description(css_var) do
    Map.get(css_var, :description) || Map.get(css_var, :doc)
  end

  @doc false

  attr :selectors, :list, required: true

  def selectors_table(assigns) do
    ~H"""
    <div class="mt-4 overflow-x-auto">
      <table class="w-full min-w-xl table-fixed text-left text-sm">
        <.reference_colgroup layout={:two} />
        <thead class="border-b border-default text-xs tracking-wider text-muted uppercase">
          <tr>
            <th class="py-3 pr-6 font-medium">Selector</th>
            <th class="py-3 font-medium">Description</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-default">
          <tr :for={selector <- @selectors} class="align-top">
            <td class="py-4 pr-6 leading-6">
              <code class="rounded bg-strong px-1 py-0.5 font-mono text-xs text-default">
                {selector.selector}
              </code>
            </td>
            <td class="py-4 leading-6 text-toned">
              {selector.description}
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc false

  attr :states, :list, required: true

  def states_table(assigns) do
    ~H"""
    <div class="mt-4 overflow-x-auto">
      <table class="w-full min-w-xl table-fixed text-left text-sm">
        <.reference_colgroup layout={:states} />
        <thead class="border-b border-default text-xs tracking-wider text-muted uppercase">
          <tr>
            <th class="py-3 pr-6 font-medium">State</th>
            <th class="py-3 pr-6 font-medium">Description</th>
            <th class="py-3 font-medium">CSS selector</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-default">
          <tr :for={state <- @states} class="align-top">
            <td class="py-4 pr-6 whitespace-nowrap">
              <code class={code_class()}>{state.name}</code>
            </td>
            <td class="py-4 pr-6 leading-6 text-toned">{state.description}</td>
            <td class="py-4 leading-6">
              <code class={code_value_class()}>{state.selector}</code>
            </td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc false

  attr :keyboard, :list, required: true

  def keyboard_table(assigns) do
    ~H"""
    <div class="mt-4 overflow-x-auto">
      <table class="w-full min-w-xl table-fixed text-left text-sm">
        <.reference_colgroup layout={:two} />
        <thead class="border-b border-default text-xs tracking-wider text-muted uppercase">
          <tr>
            <th class="py-3 pr-6 font-medium">Keys</th>
            <th class="py-3 font-medium">Description</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-default">
          <tr :for={kbd <- @keyboard} class="align-top">
            <td class="py-4 pr-6 whitespace-nowrap">
              <code class="rounded bg-strong px-1 py-0.5 font-mono text-xs text-default">
                {kbd.keys}
              </code>
            </td>
            <td class="py-4 leading-6 text-toned">{kbd.description}</td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc false

  attr :doc, :string, default: nil
  attr :values, :list, default: []
  attr :number, :boolean, default: false
  attr :default, :any, default: nil

  def attribute_description(assigns) do
    assigns = assign(assigns, :values, visible_values(assigns.values))

    ~H"""
    <div class="space-y-1">
      <Markdown.prose :if={@doc} content={@doc} />
      <p :if={@values != []} class="mt-3 text-xs">
        Values:
        <code class={code_value_class()}>{Enum.map_join(@values, ", ", &value_label/1)}</code><span :if={
          @number
        }> or a number</span>
      </p>
      <p :if={@default != nil} class="mt-3 text-xs">
        Default: <code class={code_value_class()}>{default_label(@default)}</code>
      </p>
    </div>
    """
  end

  # A boolean `values: [true, false]` is not a choice worth spelling out; the
  # Type column already communicates it.
  defp visible_values([true, false]), do: []
  defp visible_values(values) when is_list(values), do: values
  defp visible_values(_values), do: []

  defp value_label(value), do: to_string(value)

  @doc false

  attr :item, :map, required: true

  def type_cell(assigns) do
    values = assigns.item |> type_values() |> with_number(assigns.item)
    type = type_label(assigns.item)
    assigns = assign(assigns, values: values, type: type)

    ~H"""
    <code :if={@values == []} class={code_value_class()}>{@type}</code>
    <span :if={@values != []} class="group relative inline-flex" tabindex="0">
      <code class={code_value_class()}>{@type}</code>
      <span
        role="tooltip"
        class={[
          "absolute bottom-full left-0 z-10 mb-1.5 hidden w-max max-w-64 rounded-md bg-inverted px-2 py-1.5",
          "pointer-events-none text-xs whitespace-normal text-inverted shadow-lg",
          "group-focus-within:block group-hover:block"
        ]}
      >
        {Enum.map_join(@values, " | ", &to_string/1)}
      </span>
    </span>
    """
  end

  # A free-form size declared as `:any` takes a preset string or a number of
  # pixels, so document both alternatives rather than the internal type.
  defp type_label(%{number: true}), do: "string | number"
  defp type_label(%{type: {:struct, module}}), do: inspect(module)
  defp type_label(item), do: item[:type] || :string

  defp with_number(values, %{number: true}), do: values ++ ["number"]
  defp with_number(values, _item), do: values

  defp type_values(%{type: type}) when type in [:boolean, "boolean"], do: []
  defp type_values(%{values: values}) when is_list(values) and values != [], do: values

  defp type_values(attr) do
    case values_for(attr) do
      values when is_list(values) and values != [] -> values
      _ -> []
    end
  end

  defp values_for(attr) do
    case attr[:opts] do
      opts when is_list(opts) -> Keyword.get(opts, :values)
      _ -> nil
    end
  end

  defp code_class do
    "rounded bg-inverted px-1.5 py-0.75 font-semibold font-mono text-xs text-inverted"
  end

  defp code_value_class do
    "rounded bg-strong px-1.5 py-1 font-mono text-xs text-default"
  end

  defp default_label(value), do: inspect(value)

  @doc """
  Renders the lifecycle status badge for a component.
  """

  attr :status, :atom, required: true
  attr :class, :any, default: nil

  def status_badge(assigns) do
    assigns =
      assigns
      |> assign(:color, status_badge_color(assigns.status))
      |> assign(:icon, status_icon(assigns.status))

    ~H"""
    <Components.badge
      class={["capitalize", @class]}
      variant="subtle"
      color={@color}
      size="sm"
      icon={@icon}
    >
      {to_string(@status)}
    </Components.badge>
    """
  end

  defp status_badge_color(:stable), do: "info"
  defp status_badge_color(:draft), do: "warning"
  defp status_badge_color(_status), do: "neutral"

  # Icons are keyed by the `FlintUI.Meta` status, never by the display label, so
  # a new status raises instead of silently sharing a default.
  defp status_icon(:stable), do: "lucide-badge-check"
  defp status_icon(:draft), do: "lucide-pencil-ruler"
  defp status_icon(:deprecated), do: "lucide-archive"

  @doc false

  def required_badge(assigns) do
    ~H"""
    <Components.badge
      class="ml-1"
      variant="outline"
      color="rose"
      radius="sm"
      size="sm"
    >
      required
    </Components.badge>
    """
  end

  @doc false

  attr :source, :atom, required: true

  def source_badge(assigns) do
    assigns = assign(assigns, :color, source_badge_color(assigns.source))

    ~H"""
    <Components.badge
      class="ml-1.5"
      variant="outline"
      color={@color}
      radius="sm"
      size="sm"
    >
      {@source}
    </Components.badge>
    """
  end

  defp source_badge_color(:client), do: "info"
  defp source_badge_color(:server), do: "primary"
  defp source_badge_color(_source), do: "neutral"

  @tone_zinc %{
    rail: "border-l-border-strong",
    part: "bg-strong text-default ring-default",
    selector: "bg-subtle text-toned ring-default"
  }

  @tone_blue %{
    rail: "border-l-blue-300 dark:border-l-blue-700",
    part:
      "bg-blue-50 text-blue-700 ring-blue-200 dark:bg-blue-950/50 dark:text-blue-300 dark:ring-blue-900",
    selector:
      "bg-blue-50/70 text-blue-700 ring-blue-200 dark:bg-blue-950/30 dark:text-blue-300 dark:ring-blue-900"
  }

  @tone_emerald %{
    rail: "border-l-emerald-300 dark:border-l-emerald-700",
    part:
      "bg-emerald-50 text-emerald-700 ring-emerald-200 dark:bg-emerald-950/50 dark:text-emerald-300 dark:ring-emerald-900",
    selector:
      "bg-emerald-50/70 text-emerald-700 ring-emerald-200 dark:bg-emerald-950/30 dark:text-emerald-300 dark:ring-emerald-900"
  }

  @tone_rose %{
    rail: "border-l-rose-300 dark:border-l-rose-700",
    part:
      "bg-rose-50 text-rose-700 ring-rose-200 dark:bg-rose-950/50 dark:text-rose-300 dark:ring-rose-900",
    selector:
      "bg-rose-50/70 text-rose-700 ring-rose-200 dark:bg-rose-950/30 dark:text-rose-300 dark:ring-rose-900"
  }

  @tone_violet %{
    rail: "border-l-violet-300 dark:border-l-violet-700",
    part:
      "bg-violet-50 text-violet-700 ring-violet-200 dark:bg-violet-950/50 dark:text-violet-300 dark:ring-violet-900",
    selector:
      "bg-violet-50/70 text-violet-700 ring-violet-200 dark:bg-violet-950/30 dark:text-violet-300 dark:ring-violet-900"
  }

  @anatomy_tones %{
    "root" => @tone_zinc,
    "trigger" => @tone_blue,
    "content" => @tone_emerald,
    "body" => @tone_emerald,
    "header" => @tone_rose,
    "footer" => @tone_rose,
    "title" => @tone_violet,
    "description" => @tone_violet,
    "action" => @tone_violet,
    "header-content" => @tone_violet
  }

  @doc false

  attr :nodes, :list, required: true

  def anatomy(assigns) do
    assigns =
      assign(assigns, :legend, %{
        tag: anatomy_tag_class(),
        part: @tone_zinc.part,
        selector: @tone_zinc.selector,
        data: anatomy_attr_class(:data),
        aria: anatomy_attr_class(:aria),
        html: anatomy_attr_class(:html)
      })

    ~H"""
    <div class="mt-4" data-anatomy>
      <ul class="mt-4 space-y-4">
        <.anatomy_node :for={node <- @nodes} node={node} />
      </ul>

      <div class="mt-6 flex flex-wrap items-center gap-1.5" data-anatomy-legend>
        <span class="mr-1 text-[10px] font-semibold tracking-wider text-muted uppercase">
          Legend
        </span>
        <span class={["rounded-md px-1.5 py-0.5 font-mono text-[11px] ring-1 ring-inset", @legend.tag]}>
          Tag
        </span>
        <span class={[
          "rounded-md px-1.5 py-0.5 font-mono text-[11px] ring-1 ring-inset",
          @legend.part
        ]}>
          Part
        </span>
        <span class={[
          "rounded-md px-1.5 py-0.5 font-mono text-[11px] ring-1 ring-inset",
          @legend.selector
        ]}>
          Selector
        </span>
        <span class={[
          "rounded-md px-1.5 py-0.5 font-mono text-[11px] ring-1 ring-inset",
          @legend.data
        ]}>
          Data
        </span>
        <span class={[
          "rounded-md px-1.5 py-0.5 font-mono text-[11px] ring-1 ring-inset",
          @legend.aria
        ]}>
          ARIA
        </span>
        <span class={[
          "rounded-md px-1.5 py-0.5 font-mono text-[11px] ring-1 ring-inset",
          @legend.html
        ]}>
          HTML
        </span>
      </div>
    </div>
    """
  end

  attr :node, :map, required: true

  defp anatomy_node(assigns) do
    part = anatomy_part(assigns.node)
    tone = Map.get(@anatomy_tones, part, @tone_zinc)

    assigns =
      assigns
      |> assign(:part, part)
      |> assign(:tone, tone)
      |> assign(:groups, anatomy_groups(assigns.node))

    ~H"""
    <li
      class={["border-l-2 py-1 pl-3", @tone.rail]}
      data-anatomy-node
      data-anatomy-part={@part}
    >
      <div class="flex flex-wrap items-center gap-1.5">
        <code class={[
          "rounded-md px-1.5 py-0.5 font-mono text-[11px] ring-1 ring-inset",
          anatomy_tag_class()
        ]}>
          {@node[:tag]}
        </code>
        <span class={[
          "rounded-md px-1.5 py-0.5 text-[10px] font-medium ring-1 ring-inset",
          @tone.part
        ]}>
          {@part}
        </span>
        <code
          :if={@node[:selector]}
          class={[
            "rounded-md px-1.5 py-0.5 font-mono text-[11px] ring-1 ring-inset",
            @tone.selector
          ]}
        >
          {@node[:selector]}
        </code>
      </div>

      <p :if={@node[:note]} class="mt-1 text-xs text-muted">{@node[:note]}</p>

      <div :if={@groups != []} class="mt-2 grid gap-1">
        <div
          :for={{kind, attrs} <- @groups}
          class="flex flex-wrap items-start gap-x-2 gap-y-1"
          data-anatomy-group={kind}
        >
          <span class="w-12 shrink-0 pt-0.5 text-[10px] font-semibold tracking-wider text-muted uppercase">
            {anatomy_group_label(kind)}
          </span>
          <div class="flex min-w-0 flex-1 flex-wrap gap-1.5">
            <span
              :for={attr <- attrs}
              class={[
                "rounded-md px-1.5 py-0.5 font-mono text-[11px] ring-1 ring-inset",
                anatomy_attr_class(kind)
              ]}
            >
              {attr}
            </span>
          </div>
        </div>
      </div>

      <ul
        :if={@node[:children] && @node[:children] != []}
        class="mt-2 space-y-3 pl-2"
      >
        <.anatomy_node :for={child <- @node[:children]} node={child} />
      </ul>
    </li>
    """
  end

  defp anatomy_part(node) do
    selector = node[:selector] || ""

    case Regex.run(~r/data-part="([^"]+)"/, selector) do
      [_, part] -> part
      _ -> "root"
    end
  end

  defp anatomy_attrs(node) do
    ((node[:hooks] || []) ++ (node[:attributes] || []))
    |> Enum.uniq()
  end

  defp anatomy_groups(node) do
    groups =
      node
      |> anatomy_attrs()
      |> Enum.group_by(&anatomy_attr_kind/1)

    for kind <- [:data, :aria, :html],
        attrs = groups[kind],
        attrs not in [nil, []],
        do: {kind, attrs}
  end

  defp anatomy_attr_kind(attr) do
    cond do
      String.starts_with?(attr, "data-") -> :data
      String.starts_with?(attr, "[data-") -> :data
      String.starts_with?(attr, "aria-") -> :aria
      attr == "role" -> :aria
      true -> :html
    end
  end

  defp anatomy_group_label(:data), do: "Data"
  defp anatomy_group_label(:aria), do: "ARIA"
  defp anatomy_group_label(:html), do: "HTML"

  defp anatomy_tag_class do
    "bg-inverted text-inverted ring-inverted"
  end

  defp anatomy_attr_class(:data) do
    "bg-sky-50 text-sky-700 ring-sky-200 dark:bg-sky-950/40 dark:text-sky-300 dark:ring-sky-900"
  end

  defp anatomy_attr_class(:aria) do
    "bg-violet-50 text-violet-700 ring-violet-200 dark:bg-violet-950/40 dark:text-violet-300 dark:ring-violet-900"
  end

  defp anatomy_attr_class(:html) do
    "text-toned ring-default"
  end
end
