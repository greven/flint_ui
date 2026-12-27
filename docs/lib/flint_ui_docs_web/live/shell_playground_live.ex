defmodule FlintUIDocsWeb.ShellPlaygroundLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocs.ShellPlayground

  @impl true
  def mount(params, _session, socket) do
    # URL state wins over the stored settings; the client hook only restores
    # from localStorage when the URL carried no shell config.
    from_url? =
      Map.has_key?(params, "preset") or
        Enum.any?(ShellPlayground.fields(), &Map.has_key?(params, Atom.to_string(&1)))

    socket =
      assign(socket,
        page_title: "Shell Playground",
        config: ShellPlayground.from_params(params),
        from_url?: from_url?,
        share_base: share_base(socket.host_uri),
        preset_options: preset_options(),
        opts: options()
      )

    {:ok, socket}
  end

  @impl true
  def handle_event("shell_setting", %{"id" => id, "value" => value}, socket) do
    case field_for_id(id) do
      nil -> {:noreply, socket}
      field -> {:noreply, put_setting(socket, field, value)}
    end
  end

  def handle_event("shell_setting", _params, socket), do: {:noreply, socket}

  def handle_event("shell_preset", %{"value" => id}, socket) do
    case ShellPlayground.preset(id) do
      nil -> {:noreply, socket}
      config -> {:noreply, socket |> assign(:config, config) |> push_apply()}
    end
  end

  def handle_event("shell_preset", _params, socket), do: {:noreply, socket}

  def handle_event("shell_reset", _params, socket) do
    if socket.assigns.config == ShellPlayground.defaults() do
      {:noreply, socket}
    else
      {:noreply, socket |> assign(:config, ShellPlayground.defaults()) |> push_apply()}
    end
  end

  def handle_event("shell_restore", params, socket) when is_map(params) do
    config = ShellPlayground.from_params(params)
    {:noreply, socket |> assign(:config, config) |> push_apply()}
  end

  def handle_event("shell_restore", _params, socket), do: {:noreply, socket}

  defp options do
    Map.new(ShellPlayground.fields(), fn field ->
      {field, ShellPlayground.options(field)}
    end)
  end

  # The preset select also offers "Custom", shown when the config deviates
  # from every preset. Selecting it is a no-op; the config only becomes
  # custom by editing the controls below.
  defp preset_options do
    ShellPlayground.presets()
    |> Enum.map(fn %{id: id, label: label} -> %{value: id, label: label} end)
    |> Kernel.++([%{value: "custom", label: "Custom"}])
  end

  defp field_for_id(id) when is_binary(id) do
    Enum.find_value(ShellPlayground.fields(), fn field ->
      if id == "shell-#{field |> Atom.to_string() |> String.replace("_", "-")}", do: field
    end)
  end

  defp field_for_id(_id), do: nil

  defp put_setting(socket, field, value) do
    config = socket.assigns.config

    if ShellPlayground.valid_value?(field, value) and Map.get(config, field) != value do
      socket
      |> assign(:config, Map.put(config, field, value))
      |> push_apply()
    else
      socket
    end
  end

  defp push_apply(socket) do
    config = socket.assigns.config

    push_event(
      socket,
      "shell_apply",
      Map.new(config, fn {field, value} -> {Atom.to_string(field), value} end)
    )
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

  defp active_preset(config) do
    Enum.find_value(ShellPlayground.presets(), fn %{id: id} ->
      if ShellPlayground.preset(id) == config, do: id
    end)
  end

  defp icon_alias(key), do: FlintUI.Icons.icon_name(key)

  attr :field, :string, required: true
  attr :label, :string, required: true
  attr :label_for, :string, default: nil
  slot :inner_block, required: true

  defp setting_row(assigns) do
    ~H"""
    <div
      class="fl-grid fl-items-center fl-gap-sm"
      style="grid-template-columns: 4.5rem minmax(0, 1fr);"
    >
      <.label for={@label_for || "#{@field}-combobox"} size="sm" class="fl-text-toned">
        {@label}
      </.label>
      {render_slot(@inner_block)}
    </div>
    """
  end

  @impl true
  def render(assigns) do
    config = assigns.config

    assigns =
      assigns
      |> assign(:props, ShellPlayground.shell_props(config))
      |> assign(:snippet, ShellPlayground.snippet(config))
      |> assign(:share_url, share_url(config, assigns.share_base))
      |> assign(:active_preset, active_preset(config))

    ~H"""
    <script :type={Phoenix.LiveView.ColocatedHook} name=".ShellPlayground">
      export default {
        mounted() {
          this.handleEvent("shell_apply", (config) => {
            for (const [field, value] of Object.entries(config)) {
              localStorage.setItem("phx:shell-" + field.replaceAll("_", "-"), value)
            }
          })

          // URL state wins: only restore the stored settings when the URL
          // carried no shell config of its own.
          if (this.el.dataset.shellFromUrl === "true") return

          const fields = JSON.parse(this.el.dataset.shellFields)
          const stored = {}
          for (const field of fields) {
            const value = localStorage.getItem("phx:shell-" + field.replaceAll("_", "-"))
            if (value !== null) stored[field] = value
          }
          if (Object.keys(stored).length > 0) this.pushEvent("shell_restore", stored)
        }
      }
    </script>

    <div
      id="shell-playground"
      phx-hook=".ShellPlayground"
      data-shell-from-url={to_string(@from_url?)}
      data-shell-fields={JSON.encode!(Enum.map(ShellPlayground.fields(), &Atom.to_string/1))}
      class="fl-flex fl-flex-col"
      style="block-size: 100dvh;"
    >
      <div
        id="shell-preview"
        class="fl-flex-1 fl-min-h-0 fl-overflow-auto fl-bg-subtle"
      >
        <div class="fl-flex fl-flex-col fl-min-h-full">
          <%= if @props.external_bar? do %>
            <.header
              id="playground-bar"
              sticky={@props.header.sticky?}
              container={@props.header.container}
              surface="solid"
              outline={@props.shell.outline}
            >
              <:brand>
                <span class="fl-font-semibold">Acme Inc</span>
              </:brand>
              <:actions>
                <.button size="sm" variant="surface">Share</.button>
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
            inset={@props.shell.inset}
            dividers={@props.shell.dividers}
            outline={@props.shell.outline}
            collapse={@props.shell.collapse}
            container={@props.shell.container}
            class={@props.shell_class}
          >
            <:banner :if={@props.slots.banner?}>
              <.alert intent="info" title="Scheduled maintenance">
                The playground is read-only on Sunday.
              </.alert>
            </:banner>

            <:header :if={@props.slots.header?} class={@props.header_slot_class}>
              <.header
                sticky={false}
                container={@props.header.container}
                surface="solid"
                outline={@props.shell.outline}
              >
                <:brand>
                  <.button
                    :if={@props.slots.sidebar?}
                    icon={icon_alias(:menu)}
                    aria-label="Open navigation"
                    square
                    size="sm"
                    class={@props.toggle_class}
                    data-drawer-toggle="playground-shell-sidebar"
                  />
                  <span class="fl-font-semibold">Acme Inc</span>
                </:brand>
                <:actions>
                  <.button size="sm" variant="surface">Share</.button>
                </:actions>
              </.header>
            </:header>

            <:sidebar :if={@props.slots.sidebar?}>
              <.navlist label="Main" class="fl-p-md">
                <.navlist_item active>Overview</.navlist_item>
                <.navlist_item>Reports</.navlist_item>
                <.navlist_item>Settings</.navlist_item>
              </.navlist>
            </:sidebar>

            <:aside :if={@props.slots.aside?}>
              <.stack gap="md" class="fl-p-md">
                <.card>
                  <:title>Details</:title>
                  <:description>Supplementary content.</:description>
                </.card>
              </.stack>
            </:aside>

            <:footer :if={@props.slots.footer?}>
              <.text size="sm" color="muted" class="fl-p-md">© 2025 Acme Inc</.text>
            </:footer>

            <.page_header title="Overview" description="A demo page inside the shell.">
              <:actions>
                <.button size="sm" variant="solid" color="primary">New report</.button>
              </:actions>
            </.page_header>

            <.page_content>
              <div class="fl-grid">
                <.card :for={i <- 1..3}>
                  <:title>Card {i}</:title>
                  <:description>Demo content for the main region.</:description>
                </.card>
              </div>
            </.page_content>
          </.shell>
        </div>
      </div>

      <%!-- Floating Controls --%>
      <div class="fl-fixed fl-bottom-0 fl-inset-x-0 fl-z-30 fl-flex fl-justify-center fl-p-md fl-pointer-events-none">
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
        size="lg"
        modal={false}
        drag="none"
        lock_scroll={false}
        close_label="Close shell settings"
      >
        <:title>Shell settings</:title>
        <:description>Compose the preview shell from props alone.</:description>

        <div class="fl-flex fl-flex-col fl-gap-md">
          <div class="fl-flex fl-flex-col fl-gap-sm">
            <span class="fl-text-xs fl-font-medium fl-text-default">Preset</span>

            <.setting_row field="shell-preset" label="Preset">
              <.select
                id="shell-preset"
                name="preset"
                aria-label="Layout preset"
                size="sm"
                value={@active_preset || "custom"}
                options={@preset_options}
                on_change="shell_preset"
              />
            </.setting_row>
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-sm">
            <span class="fl-text-xs fl-font-medium fl-text-default">Layout</span>

            <.setting_row field="shell-layout" label="Layout" label_for="shell-layout">
              <.toggle_group
                id="shell-layout"
                name="layout"
                label="Layout"
                value={@config.layout}
                on_change="shell_setting"
                size="sm"
              >
                <:toggle :for={option <- @opts.layout} value={option.value} label={option.label} />
              </.toggle_group>
            </.setting_row>

            <.setting_row field="shell-measure" label="Measure">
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

            <.setting_row field="shell-gap" label="Gap">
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
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-sm">
            <span class="fl-text-xs fl-font-medium fl-text-default">Rails</span>

            <.setting_row field="shell-rails" label="Rails">
              <.select
                id="shell-rails"
                name="rails"
                aria-label="Rails"
                size="sm"
                value={@config.rails}
                options={@opts.rails}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-sidebar-position" label="Position">
              <.select
                id="shell-sidebar-position"
                name="sidebar_position"
                aria-label="Sidebar position"
                size="sm"
                value={@config.sidebar_position}
                options={@opts.sidebar_position}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-sidebar-size" label="Sidebar">
              <.select
                id="shell-sidebar-size"
                name="sidebar_size"
                aria-label="Sidebar size"
                size="sm"
                value={@config.sidebar_size}
                options={@opts.sidebar_size}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-aside-size" label="Aside">
              <.select
                id="shell-aside-size"
                name="aside_size"
                aria-label="Aside size"
                size="sm"
                value={@config.aside_size}
                options={@opts.aside_size}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-collapse" label="Collapse">
              <.select
                id="shell-collapse"
                name="collapse"
                aria-label="Collapse breakpoint"
                size="sm"
                value={@config.collapse}
                options={@opts.collapse}
                on_change="shell_setting"
              />
            </.setting_row>
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-sm">
            <span class="fl-text-xs fl-font-medium fl-text-default">Surfaces</span>

            <.setting_row field="shell-surface" label="Surface">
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

            <.setting_row field="shell-sidebar-surface" label="Sidebar">
              <.select
                id="shell-sidebar-surface"
                name="sidebar_surface"
                aria-label="Sidebar surface"
                size="sm"
                value={@config.sidebar_surface}
                options={@opts.sidebar_surface}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-aside-surface" label="Aside">
              <.select
                id="shell-aside-surface"
                name="aside_surface"
                aria-label="Aside surface"
                size="sm"
                value={@config.aside_surface}
                options={@opts.aside_surface}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-dividers" label="Dividers">
              <.select
                id="shell-dividers"
                name="dividers"
                aria-label="Dividers"
                size="sm"
                value={@config.dividers}
                options={@opts.dividers}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-outline" label="Outline">
              <.select
                id="shell-outline"
                name="outline"
                aria-label="Outline"
                size="sm"
                value={@config.outline}
                options={@opts.outline}
                on_change="shell_setting"
              />
            </.setting_row>
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-sm">
            <span class="fl-text-xs fl-font-medium fl-text-default">Chrome</span>

            <.setting_row field="shell-banner" label="Banner">
              <.select
                id="shell-banner"
                name="banner"
                aria-label="Banner"
                size="sm"
                value={@config.banner}
                options={@opts.banner}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-header" label="Header">
              <.select
                id="shell-header"
                name="header"
                aria-label="Header slot"
                size="sm"
                value={@config.header}
                options={@opts.header}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-external-bar" label="Ext. bar">
              <.select
                id="shell-external-bar"
                name="external_bar"
                aria-label="External bar above the shell"
                size="sm"
                value={@config.external_bar}
                options={@opts.external_bar}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-footer" label="Footer">
              <.select
                id="shell-footer"
                name="footer"
                aria-label="Footer"
                size="sm"
                value={@config.footer}
                options={@opts.footer}
                on_change="shell_setting"
              />
            </.setting_row>

            <.setting_row field="shell-sticky-header" label="Sticky">
              <.select
                id="shell-sticky-header"
                name="sticky_header"
                aria-label="Sticky header"
                size="sm"
                value={@config.sticky_header}
                options={@opts.sticky_header}
                on_change="shell_setting"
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
        <:title>View code</:title>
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
          <.label for="shell-snippet" size="sm" class="fl-text-toned">HEEx</.label>
          <pre
            id="shell-snippet"
            class="fl-text-xs fl-font-mono fl-overflow-auto fl-rounded-md fl-border fl-border-default fl-bg-subtle fl-p-md"
          >{@snippet}</pre>
        </div>

        <:footer>
          <.button phx-click={FlintUI.Base.close_modal("shell-code-modal")}>Close</.button>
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
end
