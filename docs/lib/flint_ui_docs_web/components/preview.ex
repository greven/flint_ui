defmodule FlintUIDocsWeb.Preview do
  @moduledoc """
  Preview card: rendered demo, optional controls, optional code panel.

  This is a function component rather than a LiveComponent so the demo can be a
  slot. Per-preview state (control props, active code flavor, source/code view,
  and the resize size) belongs to `FlintUIDocsWeb.ComponentLive` or to the
  browser. The card forwards `state` to those layers.

  A section render receives its context through `assigns`, so the shortest call
  is to forward the whole map:

      def render_section(%{section: :examples, id: :icon} = assigns) do
        ~H\"\"\"
        <.preview {assigns}>
          <Components.button>Save</Components.button>
        </.preview>
        \"\"\"
      end

  The preview inherits `:preview_id`, `:name`, `:controls`, `:state`, `:source`,
  and `:tab` from that map. `:code`, `:codes`, `:preview_only`, and `:code_only`
  are section content, so pass them explicitly:

      <.preview {assigns} code={~s(<.button>Save</.button>)}>
        <Components.button>Save</Components.button>
      </.preview>

  A section can render more than one preview by overriding the inherited id:

      <.preview {assigns} preview_id={@preview_id <> "-grid"} preview_only>

  `code` and `codes` accept a string, a list of code flavors, or a 1-arity
  function that receives the current props. A flavor is either a map with
  `:label`, `:lang`, and `:code`, or a `{lang, code}` pair. A flavor without a
  `:lang` uses `code_lang`, which defaults to `:heex`. Each flavor becomes a tab;
  the CSS tab is just another flavor:

      codes={[
        heex: "<.button color=\\"#009966\\">Common</.button>",
        css: "[data-element=\\"button\\"] { --fl-control-color: #009966; }"
      ]}

  The demo slot receives the same props.

  Set `collapsed` to start the code panel closed; it remains expandable.

  Set `fullscreen` to offer a control that expands the demo to fill the
  browser window.

  Pass an `:actions` slot to put demo-level controls in the canvas's top-right
  corner, such as a replay button. The slot is rendered as-is, so a button can
  dispatch a client event or push a server event. Actions are ignored by
  `code_only` previews, which have no canvas:

      <.preview {assigns} code={...}>
        <:actions>
          <Components.button phx-click={JS.dispatch("fl:number:replay", to: "#revenue")}>
            Replay
          </Components.button>
        </:actions>
        <Components.number id="revenue" value={12840} animate="ticker" />
      </.preview>

  Set `chrome` to frame the demo as a window: a decorative title bar with
  macOS-style traffic lights sits above the canvas. It implies `flush`, so the
  demo is edge-to-edge.

  Set `inert_links` when the demo contains real destinations that should not
  navigate in the docs, such as a template's sidebar. The wrapper blocks anchor
  activation while the demo stays interactive.

  Set `code_only` to drop the demo canvas and controls and keep just the code
  panel: the header, flavors, source toggle, copy button, and collapse still
  work. A code-only preview needs `code` or `codes` and cannot be combined with
  `preview_only`; `controls`, `resizable`, `chrome`, and `canvas_class` are
  ignored.
  """

  use FlintUIDocsWeb, :html

  alias FlintUIDocsWeb.Docs
  alias FlintUIDocsWeb.CodeBlock
  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Highlight

  attr :preview_id, :any, default: nil
  attr :id, :any, default: nil
  attr :name, :atom, default: nil
  attr :section, :atom, default: nil
  attr :tab, :atom, default: nil
  attr :controls, :list, default: []
  attr :state, :map, default: %{}
  attr :code, :any, default: nil
  attr :codes, :any, default: nil
  attr :source, :any, default: nil
  attr :code_lang, :atom, default: :heex
  attr :preview_only, :boolean, default: false
  attr :code_only, :boolean, default: false
  attr :collapsible, :boolean, default: true
  attr :collapsed, :boolean, default: false
  attr :resizable, :boolean, default: false
  attr :fullscreen, :boolean, default: false
  attr :flush, :boolean, default: false
  attr :chrome, :boolean, default: false
  attr :inert_links, :boolean, default: false
  attr :canvas_class, :any, default: nil
  attr :class, :any, default: nil
  slot :inner_block, required: false

  slot :actions,
    required: false,
    doc: "Demo-level controls rendered in the canvas's top-right corner."

  def preview(assigns) do
    name = assigns[:name]
    preview_id = assigns[:preview_id] || assigns[:id]
    layer = if assigns[:tab] == :base, do: :base, else: :styled
    controls = controls_for(name, layer, assigns[:controls] || [])

    state =
      Map.merge(
        %{props: %{}, code_index: 0, code_view: "code", source: assigns[:source]},
        assigns[:state] || %{}
      )

    defaults = Map.new(controls, &{&1.key, &1.default})
    props = Map.merge(defaults, state.props)
    canvas_class = canvas_class(assigns[:canvas_class], props)
    flavors = resolve_flavors(assigns, props)
    index = clamp_index(state.code_index, flavors)
    active_flavor = flavors && Enum.at(flavors, index)
    source = state.source
    code_view = if source && state.code_view == "source", do: "source", else: "code"
    show_code? = active_flavor != nil and not assigns.preview_only
    code_only? = assigns.code_only
    show_canvas? = not code_only?
    below? = show_canvas? and (controls != [] or show_code?)
    tabs? = code_view == "code" and flavors != nil and length(flavors) > 1

    cond do
      code_only? and not show_code? ->
        raise ArgumentError,
              "a code-only preview needs :code or :codes and cannot also set :preview_only"

      show_canvas? and assigns[:inner_block] in [nil, []] ->
        raise ArgumentError, "a preview needs an inner_block unless :code_only is set"

      true ->
        :ok
    end

    assigns =
      assign(assigns,
        preview_id: to_string(preview_id),
        name: name,
        layer: layer,
        state: state,
        props: props,
        controls: controls,
        flavors: flavors,
        code_index: index,
        active_flavor: active_flavor,
        source: source,
        canvas_class: canvas_class,
        code_view: code_view,
        show_code?: show_code?,
        code_only?: code_only?,
        show_canvas?: show_canvas?,
        below?: below?,
        tabs?: tabs?,
        display_code: display_code(active_flavor, source, code_view),
        display_lang: display_lang(active_flavor, code_view),
        code_caption: code_caption(source, code_view)
      )

    ~H"""
    <div
      id={@preview_id}
      class={@class}
      data-preview
      data-preview-id={@preview_id}
    >
      <div class="rounded-lg shadow-lg/3">
        <div
          :if={@show_canvas?}
          id={"#{@preview_id}-stage"}
          data-preview-stage
          data-preview-id={@preview_id}
        >
          <div data-preview-frame class="relative">
            <div data-preview-resize-shell class="relative max-w-full">
              <div
                :if={@chrome}
                data-preview-chrome
                aria-hidden="true"
                class="flex items-center gap-2 rounded-t-lg border-x border-t border-default bg-subtle px-3 py-2"
              >
                <span data-preview-chrome-dot class="size-3 rounded-full bg-[#ff5f57]"></span>
                <span data-preview-chrome-dot class="size-3 rounded-full bg-[#febc2e]"></span>
                <span data-preview-chrome-dot class="size-3 rounded-full bg-[#28c840]"></span>
              </div>

              <div
                id={"#{@preview_id}-canvas"}
                data-preview-canvas
                data-preview-id={@preview_id}
                phx-hook=".PreviewResize"
                class={[
                  "group relative grid overflow-auto border border-solid border-default bg-transparent",
                  if(@chrome,
                    do: !@below? && "rounded-b-lg",
                    else: if(@below?, do: "rounded-t-lg", else: "rounded-lg")
                  ),
                  !@flush && !@chrome && "p-6 min-h-24 place-items-center",
                  @canvas_class
                ]}
              >
                <FlintUIDocsWeb.InertLinks.inert_links
                  :if={@inert_links}
                  id={"#{@preview_id}-inert-links"}
                >
                  {render_slot(@inner_block, @props)}
                </FlintUIDocsWeb.InertLinks.inert_links>

                <div :if={!@inert_links} class="fl-contents">
                  {render_slot(@inner_block, @props)}
                </div>

                <div
                  :if={@actions != []}
                  data-preview-actions
                  class="absolute top-2 right-2 z-10 flex items-center gap-1"
                >
                  {render_slot(@actions)}
                </div>
              </div>

              <div
                :if={@resizable}
                data-preview-resize-rail
                role="separator"
                aria-orientation="vertical"
                aria-controls={"#{@preview_id}-canvas"}
                aria-label="Resize preview width"
                aria-valuemin="240"
                tabindex="0"
                title="Drag to resize. Use the left and right arrow keys, or double-click to reset."
                class="group/rail absolute inset-y-0 -right-4 z-10 flex w-4 cursor-col-resize touch-none items-center justify-center rounded-full select-none outline-none"
              >
                <span
                  aria-hidden="true"
                  class={[
                    "absolute inset-y-1/4 left-1/2 w-px -translate-x-1/2 bg-radial from-foreground/15 to-transparent transition-colors",
                    "group-hover/rail:from-foreground/20 group-focus-visible/rail:from-foreground/20"
                  ]}
                ></span>
                <span
                  aria-hidden="true"
                  class={[
                    "relative flex h-8 w-2.5 flex-col items-center justify-center gap-1 rounded-full border border-default bg-surface/90 px-px shadow-sm backdrop-blur",
                    "transition-colors group-hover/rail:border-strong group-focus-visible/rail:border-strong group-focus-visible/rail:ring-2 group-focus-visible/rail:ring-primary"
                  ]}
                >
                  <span class="size-0.5 rounded-full bg-foreground/30"></span>
                  <span class="size-0.5 rounded-full bg-foreground/30"></span>
                  <span class="size-0.5 rounded-full bg-foreground/30"></span>
                </span>
              </div>
            </div>

            <div
              :if={@fullscreen}
              class="absolute right-2 bottom-2 z-10 flex items-center gap-1"
            >
              <div
                id={"#{@preview_id}-fullscreen"}
                data-preview-fullscreen-controls
                phx-hook=".PreviewFullscreen"
                class="flex items-center gap-1"
              >
                <Components.button
                  type="button"
                  data-preview-fullscreen-enter
                  aria-label="Enter fullscreen"
                  title="Enter fullscreen"
                  variant="surface"
                  size="xs"
                  square
                  depth={false}
                  icon="lucide-expand"
                  class="bg-surface/80 opacity-50 shadow-sm backdrop-blur hover:opacity-100 focus-visible:opacity-100"
                />

                <Components.button
                  type="button"
                  data-preview-fullscreen-exit
                  aria-label="Exit fullscreen"
                  title="Exit fullscreen (Esc)"
                  hidden
                  variant="surface"
                  size="xs"
                  depth={false}
                  icon="lucide-shrink"
                  class="bg-surface/80 opacity-70 shadow-sm backdrop-blur hover:opacity-100 focus-visible:opacity-100"
                >
                  Exit
                </Components.button>
              </div>
            </div>

            <span
              :if={@resizable}
              data-preview-size
              hidden
              class="pointer-events-none absolute bottom-2 left-2 rounded bg-surface/80 px-1.5 py-0.5 font-mono text-[10px] text-muted shadow-sm backdrop-blur"
            ></span>
          </div>

          <.controls
            :if={@controls != []}
            id={@preview_id}
            name={@name}
            layer={@layer}
            controls={@controls}
            props={@props}
            last={!@show_code?}
          />
        </div>

        <div
          :if={@show_code?}
          data-preview-code
          class={[
            "overflow-hidden border-default",
            if(@code_only?,
              do: "rounded-lg border",
              else: "rounded-b-lg border-x border-b"
            )
          ]}
        >
          <CodeBlock.code
            id={"#{@preview_id}-code"}
            copy_id={"#{@preview_id}-copy"}
            code={@display_code}
            lang={@display_lang}
            caption={@code_caption}
            collapsible={@collapsible}
            collapsed={@collapsed}
            bordered={false}
            rounded={false}
            panel_id={if @tabs?, do: "#{@preview_id}-code-tabpanel", else: nil}
            labelledby={if @tabs?, do: "#{@preview_id}-code-tab-#{@code_index}", else: nil}
          >
            <:tabs :if={@tabs?}>
              <div
                id={"#{@preview_id}-code-tabs"}
                role="tablist"
                aria-label="Code examples"
                phx-hook=".CodeTabs"
                class="flex min-w-0 items-center gap-0.5 overflow-x-auto rounded-md bg-foreground/5 p-0.5"
              >
                <button
                  :for={{flavor, i} <- Enum.with_index(@flavors)}
                  type="button"
                  id={"#{@preview_id}-code-tab-#{i}"}
                  role="tab"
                  aria-selected={to_string(i == @code_index)}
                  aria-controls={"#{@preview_id}-code-tabpanel"}
                  tabindex={if i == @code_index, do: "0", else: "-1"}
                  phx-click="preview_code"
                  phx-value-id={@preview_id}
                  phx-value-index={i}
                  class={code_tab(i == @code_index)}
                >
                  {flavor.label || Highlight.label(flavor.lang)}
                </button>
              </div>

              <script :type={Phoenix.LiveView.ColocatedHook} name=".CodeTabs">
                export default {
                  mounted() {
                    this.onKeydown = (event) => {
                      const keys = ["ArrowLeft", "ArrowRight", "Home", "End"]
                      if (!keys.includes(event.key)) return

                      const tabs = Array.from(this.el.querySelectorAll("[role='tab']"))
                      const current = tabs.indexOf(document.activeElement)
                      if (current === -1) return

                      let next = current
                      if (event.key === "ArrowLeft") next = (current - 1 + tabs.length) % tabs.length
                      if (event.key === "ArrowRight") next = (current + 1) % tabs.length
                      if (event.key === "Home") next = 0
                      if (event.key === "End") next = tabs.length - 1

                      event.preventDefault()
                      tabs[next].focus()
                      tabs[next].click()
                    }

                    this.el.addEventListener("keydown", this.onKeydown)
                  },
                  destroyed() {
                    this.el.removeEventListener("keydown", this.onKeydown)
                  }
                }
              </script>
            </:tabs>

            <:actions :if={@source}>
              <Components.button
                type="button"
                id={"#{@preview_id}-source-toggle"}
                phx-click="preview_view"
                phx-value-id={@preview_id}
                phx-value-view={if @code_view == "source", do: "code", else: "source"}
                variant="ghost"
                size="xs"
                icon={if @code_view == "source", do: "lucide-code", else: "lucide-file-code"}
              >
                {if @code_view == "source", do: "Code", else: "Source"}
              </Components.button>
            </:actions>
          </CodeBlock.code>
        </div>
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".PreviewFullscreen">
        export default {
          mounted() {
            this.expandedState = false
            this.stage = this.el.closest("[data-preview-stage]")
            this.onEnterClick = () => this.enter()
            this.onExitClick = () => this.exit()
            this.onKeydown = (event) => {
              if (event.key !== "Escape" || event.defaultPrevented) return
              if (!this.expanded()) return

              event.preventDefault()
              this.exit()
            }

            document.addEventListener("keydown", this.onKeydown)
            this.bind()
            this.sync()
          },

          updated() {
            this.stage = this.el.closest("[data-preview-stage]")
            if (this.expanded()) this.applyOverlay()

            this.bind()
            this.sync()
          },

          destroyed() {
            document.removeEventListener("keydown", this.onKeydown)
            this.enterButton?.removeEventListener("click", this.onEnterClick)
            this.exitButton?.removeEventListener("click", this.onExitClick)

            this.expandedState = false
            this.clearOverlay()
          },

          bind() {
            const enterButton = this.el.querySelector("[data-preview-fullscreen-enter]")
            const exitButton = this.el.querySelector("[data-preview-fullscreen-exit]")

            if (enterButton !== this.enterButton) {
              this.enterButton?.removeEventListener("click", this.onEnterClick)
              this.enterButton = enterButton
              this.enterButton?.addEventListener("click", this.onEnterClick)
            }

            if (exitButton !== this.exitButton) {
              this.exitButton?.removeEventListener("click", this.onExitClick)
              this.exitButton = exitButton
              this.exitButton?.addEventListener("click", this.onExitClick)
            }
          },

          expanded() {
            return this.expandedState === true
          },

          nestedOverlayOpen() {
            return (
              this.topLayerOpen(":modal") ||
              this.topLayerOpen(":popover-open") ||
              document.querySelector("dialog[open]") !== null
            )
          },

          topLayerOpen(selector) {
            try {
              return document.querySelector(selector) !== null
            } catch (_error) {
              return false
            }
          },

          enter() {
            if (!this.stage || this.expanded()) return

            this.savedFocus = document.activeElement
            this.savedScroll = {x: window.scrollX, y: window.scrollY}
            this.expandedState = true

            this.applyOverlay()
            this.stage.focus({preventScroll: true})
            this.setExpanded(true)
            this.sync()
          },

          exit() {
            this.collapse({restoreFocus: true})
          },

          collapse({restoreFocus}) {
            if (!this.expanded()) {
              this.sync()
              return
            }

            this.expandedState = false
            this.clearOverlay()
            this.setExpanded(false)
            this.sync()

            if (restoreFocus) {
              const target =
                this.savedFocus && this.savedFocus !== document.body
                  ? this.savedFocus
                  : this.enterButton
              const scroll = this.savedScroll
              this.savedFocus = null

              requestAnimationFrame(() => {
                if (target?.isConnected) target.focus({preventScroll: true})
                if (scroll) window.scrollTo(scroll.x, scroll.y)
              })
            }
          },

          applyOverlay() {
            if (!this.stage) return

            this.stage.setAttribute("data-preview-expanded", "")
            this.stage.setAttribute("role", "dialog")
            this.stage.setAttribute("aria-modal", "true")
            this.stage.setAttribute("aria-label", "Preview")
            this.stage.setAttribute("tabindex", "-1")
            this.lockScroll()
            this.inertSiblings(true)
          },

          clearOverlay() {
            this.stage?.removeAttribute("data-preview-expanded")
            this.stage?.removeAttribute("role")
            this.stage?.removeAttribute("aria-modal")
            this.stage?.removeAttribute("aria-label")
            this.stage?.removeAttribute("tabindex")
            this.inertSiblings(false)
            this.unlockScroll()
          },

          // The resize hook watches for this event so the canvas drops its
          // stored inline size while expanded and reapplies it on exit.
          setExpanded(expanded) {
            this.stage?.dispatchEvent(
              new CustomEvent("preview-toggle", {bubbles: true, detail: {expanded}})
            )
          },

          lockScroll() {
            if (this.locked) return

            const root = document.documentElement
            const gap = window.innerWidth - root.clientWidth
            this.lockedPadding = document.body.style.paddingRight

            if (gap > 0) {
              const padding = parseFloat(getComputedStyle(document.body).paddingRight) || 0
              document.body.style.paddingRight = `${padding + gap}px`
            }

            root.setAttribute("data-preview-scroll-lock", "")
            this.locked = true
          },

          unlockScroll() {
            if (!this.locked) return

            document.documentElement.removeAttribute("data-preview-scroll-lock")
            if (this.lockedPadding !== undefined) {
              document.body.style.paddingRight = this.lockedPadding
            }

            this.locked = false
          },

          inertSiblings(on) {
            this.inerted = this.inerted || []

            if (!on) {
              for (const element of this.inerted) element.removeAttribute("inert")
              this.inerted = []
              return
            }

            let node = this.stage

            while (node && node.parentElement && node !== document.body) {
              for (const sibling of node.parentElement.children) {
                if (sibling === node || sibling.tagName === "SCRIPT") continue
                if (sibling.hasAttribute("inert")) continue

                sibling.setAttribute("inert", "")
                this.inerted.push(sibling)
              }

              node = node.parentElement
            }
          },

          sync() {
            const expanded = this.expanded()
            if (this.enterButton) this.enterButton.hidden = expanded
            if (this.exitButton) this.exitButton.hidden = !expanded
          }
        }
      </script>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".PreviewResize">
        export default {
          mounted() {
            this.canvas = this.el
            this.frame = this.canvas.closest("[data-preview-frame]") || this.canvas
            this.shell = this.canvas.closest("[data-preview-resize-shell]") || this.canvas
            this.handle = null
            this.badge = this.frame.querySelector("[data-preview-size]")

            this.onPointerDown = (event) => {
              if (event.button !== 0 || !this.handle) return

              const rect = this.shell.getBoundingClientRect()
              this.drag = {x: event.clientX, width: rect.width}
              this.handle.setPointerCapture?.(event.pointerId)
              this.handle.focus({preventScroll: true})
              document.documentElement.setAttribute("data-preview-resizing", "")
              event.preventDefault()

              this.onPointerMove = (moveEvent) => {
                if (!this.drag) return

                this.setWidth(this.clampWidth(this.drag.width + moveEvent.clientX - this.drag.x))
              }

              this.onPointerUp = () => {
                this.drag = null
                this.save()
                this.removeDragListeners()
              }

              window.addEventListener("pointermove", this.onPointerMove)
              window.addEventListener("pointerup", this.onPointerUp)
              window.addEventListener("pointercancel", this.onPointerUp)
              window.addEventListener("blur", this.onPointerUp)
            }

            this.onKeydown = (event) => {
              const step = event.shiftKey ? 64 : 16
              const width = this.currentWidth()

              if (event.key === "ArrowLeft") this.setWidth(this.clampWidth(width - step))
              else if (event.key === "ArrowRight") this.setWidth(this.clampWidth(width + step))
              else if (event.key === "Home") this.reset()
              else return

              event.preventDefault()
              this.save()
            }

            this.onDoubleClick = () => this.reset()

            this.bind()

            if (!this.handle) return

            this.key = "flint-preview-size:" + (this.canvas.dataset.previewId || this.canvas.id)
            this.size = this.read()
            this.stage = this.canvas.closest("[data-preview-stage]")
            this.onPreviewToggle = () => this.apply()
            this.stage?.addEventListener("preview-toggle", this.onPreviewToggle)
            this.apply()
          },

          updated() {
            this.canvas = this.el
            this.frame = this.canvas.closest("[data-preview-frame]") || this.canvas
            this.shell = this.canvas.closest("[data-preview-resize-shell]") || this.canvas
            this.badge = this.frame.querySelector("[data-preview-size]")
            this.bind()

            if (!this.handle) {
              this.shell.style.removeProperty("width")
              return
            }

            if (!this.stage) {
              this.stage = this.canvas.closest("[data-preview-stage]")
              this.onPreviewToggle = () => this.apply()
              this.stage?.addEventListener("preview-toggle", this.onPreviewToggle)
            }

            if (this.size === undefined) {
              this.key = "flint-preview-size:" + (this.canvas.dataset.previewId || this.canvas.id)
              this.size = this.read()
            }

            this.apply()
          },

          bind() {
            const handle = this.frame.querySelector("[data-preview-resize-rail]")
            if (handle === this.handle) return

            this.unbind()
            this.handle = handle
            if (!this.handle) return

            this.handle.addEventListener("pointerdown", this.onPointerDown)
            this.handle.addEventListener("keydown", this.onKeydown)
            this.handle.addEventListener("dblclick", this.onDoubleClick)
          },

          unbind() {
            this.handle?.removeEventListener("pointerdown", this.onPointerDown)
            this.handle?.removeEventListener("keydown", this.onKeydown)
            this.handle?.removeEventListener("dblclick", this.onDoubleClick)
          },

          destroyed() {
            this.unbind()
            if (this.onPreviewToggle) {
              this.stage?.removeEventListener("preview-toggle", this.onPreviewToggle)
            }
            this.removeDragListeners()
          },

          removeDragListeners() {
            window.removeEventListener("pointermove", this.onPointerMove)
            window.removeEventListener("pointerup", this.onPointerUp)
            window.removeEventListener("pointercancel", this.onPointerUp)
            window.removeEventListener("blur", this.onPointerUp)
            document.documentElement.removeAttribute("data-preview-resizing")
          },

          read() {
            try {
              const value = JSON.parse(sessionStorage.getItem(this.key))
              return value && Number.isFinite(value.width) ? {width: value.width} : null
            } catch (_error) {
              return null
            }
          },

          save() {
            try {
              if (this.size) sessionStorage.setItem(this.key, JSON.stringify({width: this.size.width}))
              else sessionStorage.removeItem(this.key)
            } catch (_error) {
              // Storage can be unavailable in private browsing; resizing still works.
            }
          },

          apply() {
            if (this.expanded() || !this.size) {
              this.shell.style.removeProperty("width")
            } else {
              this.shell.style.width = `${Math.round(this.size.width)}px`
            }

            if (this.badge) {
              this.badge.hidden = !this.size
              this.badge.textContent = this.size ? `${Math.round(this.size.width)}px` : ""
            }

            this.updateAria()
          },

          reset() {
            this.size = null
            this.save()
            this.apply()
          },

          setWidth(width) {
            this.size = {width}
            this.apply()
          },

          currentWidth() {
            return this.shell.getBoundingClientRect().width
          },

          expanded() {
            const stage = this.canvas.closest("[data-preview-stage]")
            return stage !== null && stage.hasAttribute("data-preview-expanded")
          },

          maxWidth() {
            const available = this.frame?.clientWidth || this.canvas.parentElement?.clientWidth || 0
            return Math.max(240, available)
          },

          clampWidth(width) {
            return Math.max(240, Math.min(width, this.maxWidth()))
          },

          updateAria() {
            if (!this.handle) return

            const width = Math.round(this.currentWidth())
            this.handle.setAttribute("aria-valuemax", String(Math.round(this.maxWidth())))
            this.handle.setAttribute("aria-valuenow", String(width))
            this.handle.setAttribute("aria-valuetext", `${width} pixels wide`)
          }
        }
      </script>
    </div>
    """
  end

  ## Controls

  attr :id, :string, required: true
  attr :name, :atom, default: nil
  attr :layer, :atom, default: :styled
  attr :controls, :list, required: true
  attr :props, :map, required: true
  attr :last, :boolean, default: true

  defp controls(assigns) do
    ~H"""
    <div
      data-preview-controls
      class={[
        "overflow-x-auto border-x border-b border-default bg-foreground/1 px-3 py-2.5",
        "bg-[repeating-linear-gradient(135deg,rgba(0,0,0,0.025)_0,rgba(0,0,0,0.025)_1px,transparent_1px,transparent_6px)]",
        "dark:bg-[repeating-linear-gradient(135deg,rgba(255,255,255,0.025)_0,rgba(255,255,255,0.025)_1px,transparent_1px,transparent_6px)]",
        @last && "rounded-b-lg"
      ]}
    >
      <form
        id={"#{@id}-controls"}
        phx-change="preview_change"
        phx-submit="preview_change"
        class="flex flex-col gap-2.5"
      >
        <input type="hidden" name="preview_id" value={@id} />
        <% {checkbox_controls, controls} =
          Enum.split_with(@controls, &(control_kind(&1) == :checkbox)) %>
        <div
          :if={checkbox_controls != []}
          class="flex flex-wrap items-center gap-x-4 gap-y-25"
        >
          <Components.checkbox
            :for={control <- checkbox_controls}
            id={"#{@id}-control-#{control.key}"}
            name={control.key}
            label={control.label}
            checked={Map.get(@props, control.key)}
            size="sm"
          />
        </div>
        <div :if={controls != []} class="flex flex-wrap items-center gap-2.5">
          <%= for control <- controls do %>
            <%= case control_kind(control) do %>
              <% :select -> %>
                <Components.input
                  id={"#{@id}-control-#{control.key}"}
                  type="select"
                  size="sm"
                  name={control.key}
                  value={Map.get(@props, control.key)}
                  options={select_options(control, @name, @layer)}
                >
                  <:outer_prefix class="bg-default/75">
                    <label
                      for={"#{@id}-control-#{control.key}"}
                      class="text-xs font-medium whitespace-nowrap"
                    >
                      {control.label}
                    </label>
                  </:outer_prefix>
                </Components.input>
              <% :number -> %>
                <Components.input
                  id={"#{@id}-control-#{control.key}"}
                  type="number"
                  size="sm"
                  name={control.key}
                  value={Map.get(@props, control.key)}
                  class={control_class(control)}
                  {FlintUI.Autofill.ignore_attributes()}
                >
                  <:outer_prefix class="bg-default/75">
                    <label
                      for={"#{@id}-control-#{control.key}"}
                      class="text-xs font-medium whitespace-nowrap"
                    >
                      {control.label}
                    </label>
                  </:outer_prefix>
                </Components.input>
              <% _ -> %>
                <Components.input
                  id={"#{@id}-control-#{control.key}"}
                  type="text"
                  size="sm"
                  name={control.key}
                  value={Map.get(@props, control.key)}
                  class={control_class(control)}
                  {FlintUI.Autofill.ignore_attributes()}
                >
                  <:outer_prefix class="bg-default/75">
                    <label
                      for={"#{@id}-control-#{control.key}"}
                      class="text-xs font-medium whitespace-nowrap"
                    >
                      {control.label}
                    </label>
                  </:outer_prefix>
                </Components.input>
            <% end %>
          <% end %>
        </div>
      </form>
    </div>
    """
  end

  ## Helpers

  defp controls_for(name, layer, controls) when is_list(controls) do
    if Enum.all?(controls, &is_atom/1) do
      name
      |> Docs.controls()
      |> Enum.filter(&(&1.key in controls))
      |> Enum.map(&Map.put(&1, :layer, layer))
    else
      Enum.map(controls, &Map.put(&1, :layer, layer))
    end
  end

  defp canvas_class(fun, props) when is_function(fun, 1), do: fun.(props)
  defp canvas_class(class, _props), do: class

  defp resolve_flavors(assigns, props) do
    lang = assigns[:code_lang] || :heex

    cond do
      is_function(assigns[:codes], 1) -> assigns[:codes].(props) |> normalize_codes(lang)
      assigns[:codes] not in [nil, []] -> normalize_codes(assigns[:codes], lang)
      is_function(assigns[:code], 1) -> assigns[:code].(props) |> normalize_codes(lang)
      is_binary(assigns[:code]) -> normalize_codes(assigns[:code], lang)
      is_list(assigns[:code]) -> normalize_codes(assigns[:code], lang)
      true -> nil
    end
  end

  defp display_code(_active_flavor, source, "source"), do: source.code
  defp display_code(active_flavor, _source, _view), do: active_flavor && active_flavor.code

  defp display_lang(_active_flavor, "source"), do: :heex
  defp display_lang(active_flavor, _view), do: (active_flavor && active_flavor.lang) || :heex

  defp code_caption(source, "source") do
    "#{source.callback} · #{source.path}:#{source.line}"
  end

  defp code_caption(_source, _view), do: nil

  defp normalize_codes(nil, _lang), do: nil

  defp normalize_codes(code, lang) when is_binary(code),
    do: [flavor(%{code: code}, lang)]

  defp normalize_codes(codes, lang) when is_list(codes) do
    Enum.map(codes, fn
      {pair_lang, code} when is_atom(pair_lang) and is_binary(code) ->
        flavor(%{lang: pair_lang, code: code}, lang)

      %{} = code ->
        flavor(code, lang)

      code when is_binary(code) ->
        flavor(%{code: code}, lang)
    end)
  end

  defp flavor(%{} = flavor, default_lang) do
    lang = Map.get(flavor, :lang) || default_lang

    %{
      label: Map.get(flavor, :label) || Highlight.label(lang),
      lang: lang,
      code: Map.get(flavor, :code)
    }
  end

  defp clamp_index(_index, nil), do: 0
  defp clamp_index(_index, []), do: 0
  defp clamp_index(index, flavors), do: min(max(index, 0), length(flavors) - 1)

  defp select_options(%{type: :boolean}, _name, _layer), do: ~w(true false)

  defp select_options(control, name, layer) do
    values = control[:values]

    if is_list(values) and values != [] do
      Enum.map(values, &to_string/1)
    else
      styled_values(control, name, layer) || base_attr_values(control, name)
    end
  end

  defp styled_values(%{key: key}, name, :styled) when is_atom(name) do
    case FlintUI.Styled.get(name) do
      %{props: props} ->
        case Enum.find(props, &(&1.name == key)) do
          nil -> nil
          prop -> Enum.map(prop.values, &to_string/1)
        end

      _ ->
        nil
    end
  end

  defp styled_values(_control, _name, _layer), do: nil

  defp base_attr_values(%{key: key}, name) when is_atom(name) do
    name
    |> FlintUI.Docs.attrs()
    |> Enum.find(&(&1.name == key))
    |> case do
      %{opts: opts} when is_list(opts) ->
        opts |> Keyword.get(:values, []) |> Enum.map(&to_string/1)

      _ ->
        []
    end
  end

  defp base_attr_values(_control, _name), do: []

  # A checkbox control renders on its own row above the other controls. Plain
  # booleans keep the compact `true`/`false` select.
  defp control_kind(%{type: :checkbox}), do: :checkbox
  defp control_kind(%{type: type}) when type in [:select, :boolean], do: :select
  defp control_kind(%{type: type}), do: type

  # A bare text or number input takes the browser's default character width,
  # which dwarfs the values the playground edits. The field fills its width, so
  # the control sets the width here. Selects size to their longest option.
  defp control_class(%{type: :number}) do
    [FlintUI.Autofill.ignore_class(), "w-16"]
  end

  defp control_class(%{type: type}) when type in [:string, :text] do
    [FlintUI.Autofill.ignore_class(), "w-24"]
  end

  defp control_class(_control), do: nil

  ## CSS classes

  defp code_tab(true) do
    "rounded bg-surface px-2 py-0.5 text-[11px] font-medium whitespace-nowrap text-default shadow-sm"
  end

  defp code_tab(false) do
    "rounded px-2 py-0.5 text-[11px] font-medium whitespace-nowrap text-muted transition-colors hover:text-default"
  end
end
