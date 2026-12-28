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
       opts: options()
     )}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {:noreply, assign(socket, :config, ShellPlayground.from_params(params))}
  end

  @impl true
  def handle_event("shell_setting", %{"id" => id, "value" => value}, socket) do
    case field_for_id(id) do
      nil -> {:noreply, socket}
      field -> {:noreply, put_setting(socket, field, value)}
    end
  end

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

  def handle_event("shell_preset", %{"value" => "default"}, socket),
    do: {:noreply, reset_config(socket)}

  def handle_event("shell_preset", _params, socket), do: {:noreply, socket}

  def handle_event("shell_reset", _params, socket),
    do: {:noreply, reset_config(socket)}

  defp options do
    Map.new(ShellPlayground.fields(), fn field ->
      {field, ShellPlayground.options(field)}
    end)
  end

  defp preset_options do
    [%{value: "default", label: "Default"}, %{value: "custom", label: "Custom"}]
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

  defp active_preset(config) do
    if config == ShellPlayground.defaults(), do: "default", else: "custom"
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
      |> assign(:snippet, ShellPlayground.snippet(config))
      |> assign(:share_url, share_url(config, assigns.share_base))
      |> assign(:active_preset, active_preset(config))

    ~H"""
    <div id="shell-playground" class="fl-flex fl-flex-col fl-h-dvh">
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
                <DocsComponents.brand_mock />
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
                  <DocsComponents.brand_mock />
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

            <.page_header
              title="Dashboard"
              description="A demo page inside the shell."
              description_class="-fl-mt-xs fl-text-sm"
            >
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
        drag="none"
        close_label="Close Settings"
      >
        <:title>Shell Playground Settings</:title>
        <:description>Compose the preview shell from attributes.</:description>

        <div class="fl-flex fl-flex-col fl-gap-lg">
          <div class="fl-flex fl-flex-col fl-gap-lg">
            <span class="fl-text-xs fl-font-medium fl-text-default">Preset</span>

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
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-lg">
            <span class="fl-text-xs fl-font-medium fl-text-default">Layout</span>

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
          </div>

          <.separator bleed />

          <div class="fl-flex fl-flex-col fl-gap-lg">
            <span class="fl-text-xs fl-font-medium fl-text-default">Regions</span>

            <.setting_row field="shell-rails" label="Rails" label_for="shell-rails-combobox">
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

            <.setting_radio
              field="shell-sidebar-position"
              label="Position"
              name="sidebar_position"
              value={@config.sidebar_position}
              options={@opts.sidebar_position}
            />

            <.setting_row
              field="shell-sidebar-size"
              label="Sidebar"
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
              />
            </.setting_row>

            <.setting_row field="shell-aside-size" label="Aside" label_for="shell-aside-size-combobox">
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

            <.setting_row field="shell-collapse" label="Collapse" label_for="shell-collapse-combobox">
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

          <div class="fl-flex fl-flex-col fl-gap-lg">
            <span class="fl-text-xs fl-font-medium fl-text-default">Surfaces</span>

            <.setting_row field="shell-surface" label="Surface" label_for="shell-surface-combobox">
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

            <.setting_radio
              field="shell-sidebar-surface"
              label="Sidebar"
              name="sidebar_surface"
              value={@config.sidebar_surface}
              options={@opts.sidebar_surface}
            />

            <.setting_row
              field="shell-aside-surface"
              label="Aside"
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
            <span class="fl-text-xs fl-font-medium fl-text-default">Chrome</span>

            <.setting_switch
              field="shell-banner"
              label="Banner"
              name="banner"
              checked={@config.banner == "true"}
            />

            <.setting_switch
              field="shell-header"
              label="Header"
              name="header"
              checked={@config.header == "true"}
            />

            <.setting_switch
              field="shell-external-bar"
              label="Ext. bar"
              name="external_bar"
              checked={@config.external_bar == "true"}
            />

            <.setting_switch
              field="shell-footer"
              label="Footer"
              name="footer"
              checked={@config.footer == "true"}
            />

            <.setting_switch
              field="shell-sticky-header"
              label="Sticky"
              name="sticky_header"
              checked={@config.sticky_header == "true"}
            />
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

  attr :field, :string, required: true
  attr :label, :string, required: true
  attr :label_for, :string, default: nil
  slot :inner_block, required: true

  defp setting_row(assigns) do
    ~H"""
    <div
      class="fl-grid fl-items-center fl-gap-lg"
      style="grid-template-columns: 5rem minmax(0, 1fr);"
    >
      <.label for={@label_for} size="sm" class="fl-text-toned">
        {@label}
      </.label>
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
          aria-label={@label}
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

  # Native checkboxes only push phx-change through their form
  defp setting_switch(assigns) do
    ~H"""
    <.setting_row field={@field} label={@label} label_for={@field}>
      <form id={"#{@field}-form"} phx-change={@event} class="fl-flex fl-justify-end">
        <.switch id={@field} name={@name} checked={@checked} size="sm" />
      </form>
    </.setting_row>
    """
  end
end
