defmodule FlintUIDocsWeb.ShellLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocs.ShellPlayground
  alias FlintUIDocsWeb.DocsComponents

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       page_title: "Shell Playground",
       share_base: share_base(socket.host_uri),
       preset_options: preset_options(),
       snippet_flavor: :flint,
       opts: options(),
       region_layout_options: ShellPlayground.region_layout_options()
     )}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    config = ShellPlayground.from_params(params)
    socket = assign(socket, :config, config)

    # Query params the playground no longer knows (such as sidebar_collapsed
    # from before the mini rail folded into the mode radio) are dropped from
    # the address bar, so stale links self-heal instead of overriding the
    # current config.
    known = Enum.map(ShellPlayground.fields(), &Atom.to_string/1)

    if connected?(socket) and Map.keys(params) -- known != [] do
      case config |> ShellPlayground.to_params() |> URI.encode_query() do
        "" -> {:noreply, push_patch(socket, to: ~p"/playground/shell", replace: true)}
        query -> {:noreply, push_patch(socket, to: "/playground/shell?#{query}", replace: true)}
      end
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_event("shell_setting", %{"id" => id, "value" => value}, socket) do
    case field_for_id(id) do
      nil -> {:noreply, socket}
      field -> {:noreply, put_setting(socket, field, value)}
    end
  end

  # Region section switches spawn or omit their region and disable the
  # section's controls. The mapping to config values is not a plain field
  # write, so it lives here: the header/footer switches own the off state
  # their layout radio no longer carries, and the rail switches recombine
  # the rails value keeping the other rail's state.
  def handle_event("shell_section", %{"_target" => [name]} = params, socket)
      when is_binary(name) do
    enabled = Map.get(params, name) == "true"
    rails = socket.assigns.config.rails

    case name do
      "section_header" ->
        {:noreply, put_setting(socket, :header, if(enabled, do: "internal", else: "off"))}

      "section_footer" ->
        {:noreply, put_setting(socket, :footer, if(enabled, do: "internal", else: "off"))}

      "section_sidebar" ->
        {:noreply,
         put_setting(socket, :rails, ShellPlayground.set_rail(rails, :sidebar, enabled))}

      "section_aside" ->
        {:noreply, put_setting(socket, :rails, ShellPlayground.set_rail(rails, :aside, enabled))}

      _ ->
        {:noreply, socket}
    end
  end

  def handle_event("shell_section", _params, socket), do: {:noreply, socket}

  # Radio rows and switch rows push through their form; the channel decodes
  # `_target` into the keyspace list, so a flat field name arrives as `[name]`.
  def handle_event("shell_setting", %{"_target" => [name]} = params, socket)
      when is_binary(name) do
    case field_for_name(name) do
      nil -> {:noreply, socket}
      field -> {:noreply, put_setting(socket, field, Map.get(params, name))}
    end
  end

  def handle_event("shell_setting", _params, socket), do: {:noreply, socket}

  def handle_event("shell_preset", %{"value" => "basic"}, socket),
    do: {:noreply, reset_config(socket)}

  def handle_event("shell_preset", _params, socket), do: {:noreply, socket}

  def handle_event("snippet_flavor", %{"value" => flavor}, socket)
      when flavor in ~w(flint tailwind) do
    {:noreply, assign(socket, :snippet_flavor, String.to_existing_atom(flavor))}
  end

  def handle_event("snippet_flavor", _params, socket), do: {:noreply, socket}

  def handle_event("shell_reset", _params, socket),
    do: {:noreply, reset_config(socket)}

  defp options do
    Map.new(ShellPlayground.fields(), fn field ->
      {field, ShellPlayground.options(field)}
    end)
  end

  defp preset_options do
    [%{value: "basic", label: "Basic"}, %{value: "custom", label: "Custom"}]
  end

  defp field_for_id(id) when is_binary(id) do
    Enum.find_value(ShellPlayground.fields(), fn field ->
      if id == "shell-#{field |> Atom.to_string() |> String.replace("_", "-")}", do: field
    end)
  end

  defp field_for_id(_id), do: nil

  defp field_for_name(name) when is_binary(name) do
    Enum.find(ShellPlayground.fields(), &(Atom.to_string(&1) == name))
  end

  defp put_setting(socket, field, value) do
    config = socket.assigns.config

    if ShellPlayground.valid_value?(field, value) and Map.get(config, field) != value do
      socket
      |> assign(:config, Map.put(config, field, value))
      |> patch_url()
    else
      socket
    end
  end

  # The address bar always links to the current config; replace keeps the
  # history clean while tweaking controls.
  defp patch_url(socket) do
    case socket.assigns.config |> ShellPlayground.to_params() |> URI.encode_query() do
      "" -> push_patch(socket, to: ~p"/playground/shell", replace: true)
      query -> push_patch(socket, to: "/playground/shell?#{query}", replace: true)
    end
  end

  defp share_base(%URI{} = host_uri) do
    URI.to_string(%{host_uri | path: "/playground/shell", query: nil, fragment: nil})
  end

  defp share_base(_host_uri), do: url(~p"/playground/shell")

  defp share_url(config, share_base) do
    case config |> ShellPlayground.to_params() |> URI.encode_query() do
      "" -> share_base
      query -> "#{share_base}?#{query}"
    end
  end

  # The theme and scheme only re-skin the preview, so they never turn the preset Custom.
  defp active_preset(config) do
    if Map.drop(config, [:theme, :scheme]) ==
         Map.drop(ShellPlayground.defaults(), [:theme, :scheme]),
       do: "basic",
       else: "custom"
  end

  defp reset_config(socket) do
    if socket.assigns.config == ShellPlayground.defaults() do
      socket
    else
      socket |> assign(:config, ShellPlayground.defaults()) |> patch_url()
    end
  end

  defp icon_alias(key), do: FlintUI.Icons.icon_name(key)

  @impl true
  def render(assigns) do
    config = assigns.config

    assigns =
      assigns
      |> assign(:props, ShellPlayground.shell_props(config))
      |> assign(:snippet, ShellPlayground.snippet(config, assigns.snippet_flavor))
      |> assign(:demo, ShellPlayground.content(config.content))
      |> assign(:theme_props, ShellPlayground.theme_props(config))
      |> assign(:share_url, share_url(config, assigns.share_base))
      |> assign(:active_preset, active_preset(config))

    ~H"""
    <script :type={Phoenix.LiveView.ColocatedHook} name=".ShellPlayground">
      export default {
        mounted() {
          this.controller = new AbortController()
          const root = document.documentElement
          this.previousInline = root.style.cssText

          const defaults = this.themeData().defaults
          const storedAttr = (key, fallback) => {
            const stored = localStorage.getItem(key)
            return stored && stored !== fallback ? stored : null
          }
          this.previousAttrs = [
            ["data-theme", storedAttr("phx:preset", defaults.theme)],
            ["data-color-scheme", storedAttr("phx:scheme", defaults.scheme)],
            ["data-palette", storedAttr("phx:palette", defaults.palette)],
            ["data-icon-set", storedAttr("phx:icon-set", defaults.icon_set)],
          ]
          this.applyTheme()

          window.addEventListener(
            "keydown",
            (event) => {
              const target = event.target
              if (
                target instanceof HTMLElement &&
                (target.isContentEditable ||
                  ["INPUT", "TEXTAREA", "SELECT"].includes(target.tagName))
              ) {
                return
              }

              if (event.metaKey || event.ctrlKey || event.altKey || event.shiftKey || event.repeat) {
                return
              }

              const key = event.key.toLowerCase()

              if (key === "d") {
                event.preventDefault()
                const current =
                  document.querySelector("#shell-playground")?.getAttribute("data-color-scheme") ||
                  "system"
                const resolved =
                  current === "system"
                    ? window.matchMedia("(prefers-color-scheme: dark)").matches
                      ? "dark"
                      : "light"
                    : current
                this.pushEvent("shell_setting", {
                  id: "shell-scheme",
                  value: resolved === "dark" ? "light" : "dark",
                })
              } else if (key === "s") {
                event.preventDefault()
                document.querySelector("#shell-settings-trigger")?.click()
              }
            },
            { signal: this.controller.signal },
          )
        },
        updated() {
          this.applyTheme()
        },
        destroyed() {
          this.controller.abort()
          const root = document.documentElement
          root.style.cssText = this.previousInline
          for (const [attr, value] of this.previousAttrs) {
            if (value === null) {
              root.removeAttribute(attr)
            } else {
              root.setAttribute(attr, value)
            }
          }
        },
        applyTheme() {
          const theme = this.el.getAttribute("data-playground-theme") || "default"
          if (theme === this.appliedTheme) return
          this.appliedTheme = theme
          const data = this.themeData()
          const settings = { ...(data.themePresets[theme] || data.themePresets.default) }
          // The playground scopes its own scheme control to its root element,
          // so leave the page's scheme and icon set untouched.
          const root = document.documentElement
          settings.scheme = root.getAttribute("data-color-scheme") || settings.scheme
          settings.icon_set = root.getAttribute("data-icon-set") || settings.icon_set
          window.dispatchEvent(new CustomEvent("phx:preview-theme", { detail: settings }))
        },
        themeData() {
          return JSON.parse(document.getElementById("flint-theme-data").textContent)
        },
      }
    </script>
    <div
      id="shell-playground"
      phx-hook=".ShellPlayground"
      class="fl-flex fl-flex-col fl-h-dvh"
      data-playground-theme={if @config.theme == "default", do: nil, else: @config.theme}
      data-color-scheme={@config.scheme}
    >
      <div
        id="shell-preview"
        class="fl-flex-1 fl-min-h-0 fl-overflow-auto fl-bg-default"
      >
        <div class="fl-flex fl-flex-col fl-min-h-full">
          <%!-- With an external bar the banner stays the topmost chrome. --%>
          <%= if @props.banner_above? do %>
            <.playground_banner />
          <% end %>

          <%= if @props.external_bar? do %>
            <.header
              id="playground-bar"
              sticky={@props.header.sticky?}
              container={@props.header.container}
              surface={@props.header.surface}
              outline={@props.shell.outline}
              style={@props.header.style}
            >
              <:brand>
                <DocsComponents.brand_mock />
              </:brand>

              <:actions>
                <.button
                  size="sm"
                  variant="surface"
                  depth={@theme_props.button_depth}
                  uppercase={@theme_props.button_uppercase}
                >
                  Share
                </.button>
              </:actions>
            </.header>
          <% end %>

          <.shell
            id="playground-shell"
            layout={@props.shell.layout}
            sidebar_position={@props.shell.sidebar_position}
            sidebar_size={@props.shell.sidebar_size}
            aside_size={@props.shell.aside_size}
            gap={@props.shell.gap}
            surface={@props.shell.surface}
            sidebar_surface={@props.shell.sidebar_surface}
            aside_surface={@props.shell.aside_surface}
            footer_surface={@props.shell.footer_surface}
            footer_position={@props.shell.footer_position}
            style={@props.shell.style}
            inset={@props.shell.inset}
            dividers={@props.shell.dividers}
            outline={@props.shell.outline}
            collapse={@props.shell.collapse}
            collapse_mode={@props.shell.collapse_mode}
            sidebar_resizable={@props.shell.sidebar_resizable}
            aside_resizable={@props.shell.aside_resizable}
            container={@props.shell.container}
            class={@props.shell_class}
          >
            <:banner :if={@props.slots.banner?}>
              <.playground_banner />
            </:banner>

            <:header :if={@props.slots.header?} class={@props.header_slot_class}>
              <.header
                sticky={false}
                container={@props.header.container}
                surface={@props.header.surface}
                outline={@props.shell.outline}
              >
                <:brand>
                  <.drawer_toggle
                    :if={@props.slots.sidebar? and @config.sidebar_position == "start"}
                    theme_props={@theme_props}
                    toggle_class={@props.toggle_class}
                  />
                  <.mini_toggle
                    :if={
                      @props.slots.sidebar? and @config.collapse_mode == "mini" and
                        @config.sidebar_position == "start"
                    }
                    theme_props={@theme_props}
                  />
                  <%!-- The brand hides when the sidebar collapses: the shell
                        root's data-sidebar-collapsed drives the variant.
                        fl-shrink-0 keeps it from squishing mid-transition. --%>
                  <span
                    :if={not @props.split_bar?}
                    class="fl-shrink-0 data-sidebar-collapsed:fl-hidden"
                  >
                    <DocsComponents.brand_mock />
                  </span>
                </:brand>
                <:actions>
                  <.button
                    size="sm"
                    variant="surface"
                    depth={@theme_props.button_depth}
                    uppercase={@theme_props.button_uppercase}
                  >
                    Share
                  </.button>
                  <.drawer_toggle
                    :if={@props.slots.sidebar? and @config.sidebar_position == "end"}
                    theme_props={@theme_props}
                    toggle_class={@props.toggle_class}
                  />
                  <.mini_toggle
                    :if={
                      @props.slots.sidebar? and @config.collapse_mode == "mini" and
                        @config.sidebar_position == "end"
                    }
                    theme_props={@theme_props}
                  />
                </:actions>
              </.header>
            </:header>

            <:sidebar_header :if={@props.split_bar?} class={@props.split_bar_cell_class}>
              <div class="fl-flex fl-flex-1 fl-items-center">
                <span class="fl-shrink-0 data-sidebar-collapsed:fl-hidden">
                  <DocsComponents.brand_mock />
                </span>
              </div>
            </:sidebar_header>

            <:sidebar :if={@props.slots.sidebar?}>
              <.navlist label={@demo.nav_label}>
                <.navlist_item
                  :for={item <- @demo.nav_items}
                  active={item.active}
                  aria-label={item.label}
                >
                  <.icon name={item.icon} />
                  <span class="data-sidebar-collapsed:fl-hidden">{item.label}</span>
                </.navlist_item>
              </.navlist>
            </:sidebar>

            <:aside :if={@props.slots.aside?}>
              <.stack gap="md">
                <.card variant={@theme_props.card_variant} depth={@theme_props.card_depth}>
                  <:title>{@demo.aside_title}</:title>
                  <:description>{@demo.aside_description}</:description>
                </.card>
              </.stack>
            </:aside>

            <:footer :if={@props.slots.footer?}>
              <.text size="sm" color="muted">{@demo.footer_text}</.text>
            </:footer>

            <.page_header
              title={@demo.page_title}
              description={@demo.page_description}
              description_class="-fl-mt-xs fl-text-sm"
            >
              <:actions>
                <.button
                  size="sm"
                  variant="solid"
                  icon={@demo.page_action_icon}
                  depth={@theme_props.button_depth}
                  uppercase={@theme_props.button_uppercase}
                >
                  {@demo.page_action}
                </.button>
              </:actions>
            </.page_header>

            <.page_content class="fl-mt-md">
              <div class="fl-grid">
                <.card
                  :for={card <- @demo.cards}
                  variant={@theme_props.card_variant}
                  depth={@theme_props.card_depth}
                >
                  <div class="fl-stack fl-gap-md">
                    <.icon
                      name={card.icon}
                      variant="subtle"
                      shape="circle"
                      color="primary"
                      size="lg"
                    />
                    <div class="fl-stack fl-gap-xs">
                      <span class="fl-text-xs fl-font-medium fl-text-muted fl-uppercase">
                        {card.label}
                      </span>
                      <div class="fl-cluster fl-items-center fl-gap-sm">
                        <span class="fl-text-2xl fl-font-medium">{card.value}</span>
                        <.badge color={card.color} size="sm">{card.delta}</.badge>
                      </div>
                    </div>
                  </div>
                </.card>
              </div>
            </.page_content>
          </.shell>
        </div>
      </div>

      <%!-- Floating Controls --%>
      <div
        class="fl-fixed fl-inset-x-0 fl-z-30 fl-flex fl-justify-center fl-p-md fl-pointer-events-none"
        style="bottom: 12px;"
      >
        <.group
          id="shell-floating-bar"
          surface="solid"
          spacing="lg"
          class="fl-pointer-events-auto fl-shadow-md"
          pill
        >
          <.button
            id="shell-back-to-docs"
            navigate={~p"/"}
            icon={icon_alias(:arrow_left)}
            variant="ghost"
            size="sm"
          >
            Back to Docs
          </.button>
          <.button
            id="shell-view-code"
            variant="ghost"
            size="sm"
            phx-click={FlintUI.Base.open_modal("shell-code-modal")}
          >
            View Code
          </.button>
          <.button
            id="shell-settings-trigger"
            icon={icon_alias(:menu)}
            aria-label="Open settings"
            variant="solid"
            size="sm"
            color="primary"
            data-drawer-toggle="shell-settings"
            square
          />
        </.group>
      </div>

      <.drawer
        id="shell-settings"
        side="end"
        size="md"
        drag="none"
        close_label="Close Settings"
      >
        <:title>Shell Playground Settings</:title>
        <:description>Compose the preview shell from attributes.</:description>

        <div class="fl-flex fl-flex-col fl-gap-xl">
          <% header_on = @config.header != "off" %>
          <% sidebar_on = @config.rails in ~w(sidebar both) %>
          <% aside_on = @config.rails in ~w(aside both) %>
          <% footer_on = @config.footer != "off" %>

          <div class="fl-flex fl-flex-col fl-gap-lg">
            <.setting_section_title title="Settings" />

            <.setting_row field="shell-preset" label="Preset" label_for="shell-preset-combobox">
              <.select
                id="shell-preset"
                name="preset"
                aria-label="Layout preset"
                size="sm"
                value={@active_preset}
                options={@preset_options}
                on_change="shell_preset"
              />
            </.setting_row>

            <.setting_row field="shell-theme" label="Theme" label_for="shell-theme-combobox">
              <.select
                id="shell-theme"
                name="theme"
                aria-label="Theme"
                size="sm"
                value={@config.theme}
                options={@opts.theme}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-scheme" label="Scheme" label_for="shell-scheme-combobox">
              <.select
                id="shell-scheme"
                name="scheme"
                aria-label="Color scheme"
                size="sm"
                value={@config.scheme}
                options={@opts.scheme}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-surface" label="Background" label_for="shell-surface-combobox">
              <.select
                id="shell-surface"
                name="surface"
                aria-label="Shell surface"
                size="sm"
                value={@config.surface}
                options={@opts.surface}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_switch
              field="shell-dividers"
              label="Dividers"
              name="dividers"
              checked={@config.dividers == "true"}
            />

            <.setting_switch
              field="shell-outline"
              label="Outline"
              name="outline"
              checked={@config.outline == "true"}
            />
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-lg">
            <.setting_section_title title="Layout" />

            <.setting_radio
              field="shell-layout"
              label="Layout"
              name="layout"
              value={@config.layout}
              options={@opts.layout}
            />

            <.setting_row field="shell-measure" label="Measure" label_for="shell-measure-combobox">
              <.select
                id="shell-measure"
                name="measure"
                aria-label="Measure"
                size="sm"
                value={@config.measure}
                options={@opts.measure}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-gap" label="Gap" label_for="shell-gap-combobox">
              <.select
                id="shell-gap"
                name="gap"
                aria-label="Gap"
                size="sm"
                value={@config.gap}
                options={@opts.gap}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_switch
              field="shell-banner"
              label="Banner"
              name="banner"
              checked={@config.banner == "true"}
            />
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-lg">
            <.setting_section_title
              title="Header"
              switch_id="shell-section-header"
              switch_name="section_header"
              checked={header_on}
            />

            <.setting_radio
              field="shell-header"
              label="Layout"
              name="header"
              value={if(header_on, do: @config.header, else: "internal")}
              options={@region_layout_options}
              aria_label="Header layout"
              disabled={!header_on}
            />

            <.setting_row
              field="shell-header-surface"
              label="Surface"
              label_for="shell-header-surface-combobox"
            >
              <.select
                id="shell-header-surface"
                name="header_surface"
                aria-label="Header surface"
                size="sm"
                value={@config.header_surface}
                options={@opts.header_surface}
                on_change="shell_setting"
                disabled={!header_on}
              />
            </.setting_row>

            <.setting_switch
              field="shell-sticky-header"
              label="Sticky"
              name="sticky_header"
              checked={@config.sticky_header == "true"}
              disabled={!header_on}
            />

            <.setting_switch
              field="shell-split-bar"
              label="Split Bar"
              name="split_bar"
              checked={@config.split_bar == "true"}
              disabled={!header_on or @config.header != "internal" or !sidebar_on}
            />
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-lg">
            <.setting_section_title
              title="Sidebar"
              switch_id="shell-section-sidebar"
              switch_name="section_sidebar"
              checked={sidebar_on}
            />

            <.setting_radio
              field="shell-sidebar-position"
              label="Position"
              name="sidebar_position"
              value={@config.sidebar_position}
              options={@opts.sidebar_position}
              disabled={!sidebar_on}
            />

            <.setting_radio
              field="shell-collapse-mode"
              label="Mode"
              name="collapse_mode"
              value={@config.collapse_mode}
              options={@opts.collapse_mode}
              aria_label="Sidebar collapse mode"
              disabled={!sidebar_on or @config.collapse == "never"}
            />

            <.setting_row
              field="shell-sidebar-size"
              label="Size"
              label_for="shell-sidebar-size-combobox"
            >
              <.select
                id="shell-sidebar-size"
                name="sidebar_size"
                aria-label="Sidebar size"
                size="sm"
                value={@config.sidebar_size}
                options={@opts.sidebar_size}
                on_change="shell_setting"
                disabled={!sidebar_on}
              />
            </.setting_row>

            <.setting_row
              field="shell-sidebar-surface"
              label="Surface"
              label_for="shell-sidebar-surface-combobox"
            >
              <.select
                id="shell-sidebar-surface"
                name="sidebar_surface"
                aria-label="Sidebar surface"
                size="sm"
                value={@config.sidebar_surface}
                options={@opts.sidebar_surface}
                on_change="shell_setting"
                disabled={!sidebar_on}
              />
            </.setting_row>

            <.setting_row field="shell-collapse" label="Collapse" label_for="shell-collapse-combobox">
              <.select
                id="shell-collapse"
                name="collapse"
                aria-label="Collapse breakpoint"
                size="sm"
                value={@config.collapse}
                options={@opts.collapse}
                on_change="shell_setting"
                disabled={!sidebar_on}
              />
            </.setting_row>

            <.setting_switch
              field="shell-sidebar-resizable"
              label="Resize"
              name="sidebar_resizable"
              checked={@config.sidebar_resizable == "true"}
              disabled={!sidebar_on}
            />
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-lg">
            <.setting_section_title
              title="Aside"
              switch_id="shell-section-aside"
              switch_name="section_aside"
              checked={aside_on}
            />

            <.setting_row field="shell-aside-size" label="Size" label_for="shell-aside-size-combobox">
              <.select
                id="shell-aside-size"
                name="aside_size"
                aria-label="Aside size"
                size="sm"
                value={@config.aside_size}
                options={@opts.aside_size}
                on_change="shell_setting"
                disabled={!aside_on}
              />
            </.setting_row>

            <.setting_row
              field="shell-aside-surface"
              label="Surface"
              label_for="shell-aside-surface-combobox"
            >
              <.select
                id="shell-aside-surface"
                name="aside_surface"
                aria-label="Aside surface"
                size="sm"
                value={@config.aside_surface}
                options={@opts.aside_surface}
                on_change="shell_setting"
                disabled={!aside_on}
              />
            </.setting_row>

            <.setting_switch
              field="shell-aside-resizable"
              label="Resize"
              name="aside_resizable"
              checked={@config.aside_resizable == "true"}
              disabled={!aside_on}
            />
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-lg">
            <.setting_section_title
              title="Footer"
              switch_id="shell-section-footer"
              switch_name="section_footer"
              checked={footer_on}
            />

            <.setting_radio
              field="shell-footer"
              label="Layout"
              name="footer"
              value={if(footer_on, do: @config.footer, else: "internal")}
              options={@region_layout_options}
              aria_label="Footer layout"
              disabled={!footer_on}
            />

            <.setting_row
              field="shell-footer-surface"
              label="Surface"
              label_for="shell-footer-surface-combobox"
            >
              <.select
                id="shell-footer-surface"
                name="footer_surface"
                aria-label="Footer surface"
                size="sm"
                value={@config.footer_surface}
                options={@opts.footer_surface}
                on_change="shell_setting"
                disabled={!footer_on}
              />
            </.setting_row>
          </div>
        </div>

        <:footer>
          <.button
            id="shell-reset"
            variant="surface"
            size="sm"
            phx-click="shell_reset"
            disabled={@config == ShellPlayground.defaults()}
          >
            Reset
          </.button>
          <.button
            variant="solid"
            color="primary"
            size="sm"
            phx-click={FlintUI.Base.close_drawer("shell-settings")}
          >
            Done
          </.button>
        </:footer>
      </.drawer>

      <.modal id="shell-code-modal" size="lg">
        <:title>View Code</:title>
        <:description>
          Share this URL to restore the configuration, or copy the HEEx for the current shell.
        </:description>

        <.textarea
          id="shell-code-url"
          name="shell_url"
          label="Share URL"
          value={@share_url}
          readonly
          autogrow
          resize="none"
          size="sm"
          class="fl-font-mono"
        />

        <div class="fl-stack fl-gap-sm fl-mt-md">
          <div class="fl-cluster fl-justify-between fl-items-center">
            <span id="shell-snippet-label" class="fl-text-xs fl-font-medium fl-text-toned">HEEx</span>
            <form phx-change="snippet_flavor">
              <.radio_group
                id="shell-snippet-flavor"
                name="value"
                value={Atom.to_string(@snippet_flavor)}
                orientation="horizontal"
                size="sm"
                aria-label="Snippet utility flavor"
              >
                <:radio value="flint" label="Flint UI" />
                <:radio value="tailwind" label="Tailwind" />
              </.radio_group>
            </form>
          </div>
          <.scroll_area
            id="shell-snippet-scroll"
            orientation="both"
            fade
            class="fl-rounded-md fl-border fl-border-default fl-bg-subtle"
            style="block-size: 20rem"
          >
            <pre
              id="shell-snippet"
              aria-labelledby="shell-snippet-label"
              class="fl-text-xs fl-font-mono fl-p-md"
            >{@snippet}</pre>
          </.scroll_area>
        </div>

        <:footer>
          <.copy_button
            id="shell-copy-url"
            value={@share_url}
            text="Copy URL"
            variant="surface"
          />
          <.copy_button
            id="shell-copy-snippet"
            from="shell-snippet"
            text="Copy HEEx"
            variant="solid"
            color="primary"
            success_color="success"
          />
        </:footer>
      </.modal>
    </div>
    """
  end

  # The announcement banner
  defp playground_banner(assigns) do
    ~H"""
    <.alert
      intent="info"
      show_icon={false}
      color="teal"
      spacing="sm"
      shadow={false}
      class="fl-rounded-none"
    >
      <div class="fl-flex fl-items-center fl-gap-md">
        <.icon name="lucide-megaphone" />
        <span>The playground is read-only next Sunday on the 1st of April.</span>
      </div>
    </.alert>
    """
  end

  attr :field, :string, required: true
  attr :label, :string, required: true
  attr :label_for, :string, default: nil
  slot :inner_block, required: true

  defp setting_row(assigns) do
    ~H"""
    <div
      class="fl-grid fl-items-center fl-gap-lg"
      style="grid-template-columns: 7rem minmax(0, 1fr);"
    >
      <%= if @label_for do %>
        <.label for={@label_for} size="sm" class="fl-text-toned">
          {@label}
        </.label>
      <% else %>
        <span class="fl-text-xs fl-font-medium fl-text-toned">{@label}</span>
      <% end %>
      {render_slot(@inner_block)}
    </div>
    """
  end

  attr :field, :string, required: true
  attr :label, :string, required: true
  attr :name, :string, required: true
  attr :value, :string, required: true
  attr :options, :list, required: true
  attr :event, :string, default: "shell_setting"
  attr :aria_label, :string, default: nil
  attr :disabled, :boolean, default: false

  # Native radios only push phx-change through their form
  defp setting_radio(assigns) do
    ~H"""
    <.setting_row field={@field} label={@label}>
      <form id={"#{@field}-form"} phx-change={@event}>
        <.radio_group
          id={@field}
          name={@name}
          value={@value}
          orientation="horizontal"
          size="sm"
          aria-label={@aria_label || @label}
          disabled={@disabled}
        >
          <:radio :for={option <- @options} value={option.value} label={option.label} />
        </.radio_group>
      </form>
    </.setting_row>
    """
  end

  attr :field, :string, required: true
  attr :label, :string, required: true
  attr :name, :string, required: true
  attr :checked, :boolean, required: true
  attr :event, :string, default: "shell_setting"
  attr :disabled, :boolean, default: false

  # Native checkboxes only push phx-change through their form
  defp setting_switch(assigns) do
    ~H"""
    <.setting_row field={@field} label={@label} label_for={@field}>
      <form id={"#{@field}-form"} phx-change={@event} class="fl-flex fl-justify-start">
        <.switch id={@field} name={@name} checked={@checked} size="sm" disabled={@disabled} />
      </form>
    </.setting_row>
    """
  end

  # The mobile drawer toggle follows the sidebar position: the header's
  # leading side for a start sidebar, its trailing side for an end sidebar.
  attr :theme_props, :map, required: true
  attr :toggle_class, :string, required: true

  defp drawer_toggle(assigns) do
    ~H"""
    <.button
      icon={icon_alias(:menu)}
      aria-label="Open navigation"
      square
      size="sm"
      variant="ghost"
      depth={@theme_props.button_depth}
      class={@toggle_class}
      data-drawer-toggle="playground-shell-sidebar"
    />
    """
  end

  # The mini rail toggle appears only in mini mode, where it replaces the
  # drawer toggle. It flips the rail client-side through the shell command;
  # the shell hook swaps the glyph (data-icon-collapsed/expanded) and
  # aria-pressed to match the visible state, so no server round-trip or
  # config field is involved.
  attr :theme_props, :map, required: true

  defp mini_toggle(assigns) do
    ~H"""
    <.button
      id="shell-mini-toggle"
      aria-label="Toggle mini rail"
      square
      size="sm"
      variant="ghost"
      depth={@theme_props.button_depth}
      phx-click={FlintUI.Base.toggle_shell_sidebar("playground-shell")}
      data-shell-mini-toggle
      data-icon-collapsed={icon_alias(:panel_open)}
      data-icon-expanded={icon_alias(:panel_close)}
    >
      <.icon name={icon_alias(:panel_close)} data-shell-mini-icon />
    </.button>
    """
  end

  attr :title, :string, required: true
  attr :switch_id, :string, default: nil
  attr :switch_name, :string, default: nil
  attr :checked, :boolean, default: false

  # A section title; region sections carry a master switch that spawns or
  # omits the region and disables the section's controls. The title labels
  # the switch, so clicking it toggles the region too.
  defp setting_section_title(assigns) do
    ~H"""
    <div class="fl-flex fl-items-center fl-justify-between fl-gap-lg">
      <%= if @switch_id do %>
        <.label for={@switch_id} size="sm" class="fl-text-xs fl-font-medium fl-text-default">
          {@title}
        </.label>
        <form id={"#{@switch_id}-form"} phx-change="shell_section" class="fl-flex">
          <.switch id={@switch_id} name={@switch_name} checked={@checked} size="sm" />
        </form>
      <% else %>
        <span class="fl-text-xs fl-font-medium fl-text-default">{@title}</span>
      <% end %>
    </div>
    """
  end
end
