defmodule FlintUIDocsWeb.ThemesLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocs.ThemePreview

  @icon_sets [
    %{value: "lucide", label: "Lucide", icon: "lucide-feather"},
    %{value: "heroicons", label: "Heroicons", icon: "hero-shield-check"},
    %{value: "phosphor", label: "Phosphor", icon: "ph-shooting-star-duotone"}
  ]

  @theme_options ThemePreview.theme_options()
  @radius_options ThemePreview.radius_options()
  @scheme_options ThemePreview.scheme_options()
  @color_groups ThemePreview.color_groups()
  @size_options ThemePreview.size_options()
  @button_variant_options ThemePreview.button_variant_options()
  @card_variant_options ThemePreview.card_variant_options()
  @input_variant_options ThemePreview.input_variant_options()
  @body_font_options ThemePreview.body_font_options()
  @heading_font_options ThemePreview.heading_font_options()
  @code_font_options ThemePreview.code_font_options()
  @depth_options ThemePreview.depth_options()

  @manifest [
    %{id: "jack", name: "Jack Shephard", seat: "23A", status: "Alive", color: "success"},
    %{id: "kate", name: "Kate Austen", seat: "27C", status: "Alive", color: "success"},
    %{id: "locke", name: "John Locke", seat: "24D", status: "Missing", color: "warning"},
    %{id: "charlie", name: "Charlie Pace", seat: "29B", status: "Deceased", color: "danger"},
    %{id: "hugo", name: "Hugo Reyes", seat: "42F", status: "Alive", color: "success"}
  ]

  @status [
    %{value: "undefined", label: "Undefined"},
    %{value: "operational", label: "Operational"},
    %{value: "malfunction", label: "Malfunction"},
    %{value: "critical", label: "Critical"},
    %{value: "destroyed", label: "Destroyed"}
  ]

  @country_islands [
    %{code: "se", name: "Sweden", islands: 267_570},
    %{code: "no", name: "Norway", islands: 239_057},
    %{code: "fi", name: "Finland", islands: 198_146},
    %{code: "ca", name: "Canada", islands: 52_455},
    %{code: "cl", name: "Chile", islands: 43_471},
    %{code: "us", name: "United States", islands: 28_449},
    %{code: "id", name: "Indonesia", islands: 17_508},
    %{code: "jp", name: "Japan", islands: 14_125}
  ]

  @impl true
  def mount(params, _session, socket) do
    url_settings = ThemePreview.from_preset(params["preset"])

    socket =
      socket
      |> assign(
        page_title: "Themes",
        settings: Map.merge(ThemePreview.defaults(), url_settings),
        url_settings: url_settings,
        share_base: share_base(socket.host_uri),
        preview: nil,
        history: [],
        future: [],
        icon_sets: @icon_sets,
        theme_options: @theme_options,
        radius_options: @radius_options,
        scheme_options: @scheme_options,
        color_groups: @color_groups,
        size_options: @size_options,
        button_variant_options: @button_variant_options,
        card_variant_options: @card_variant_options,
        input_variant_options: @input_variant_options,
        body_font_options: @body_font_options,
        heading_font_options: @heading_font_options,
        code_font_options: @code_font_options,
        depth_options: @depth_options,
        manifest: @manifest,
        country_islands: @country_islands,
        status: @status
      )

    {:ok, socket}
  end

  @impl true
  def handle_event("themes_setting", %{"id" => id, "value" => value}, socket) do
    case field_for_id(id) do
      nil -> {:noreply, socket}
      field -> {:noreply, put_setting(socket, field, value)}
    end
  end

  def handle_event("themes_setting", _params, socket), do: {:noreply, socket}

  def handle_event("themes_preview", params, socket) when is_map(params) do
    preview = ThemePreview.from_params(params, socket.assigns.settings)

    {:noreply,
     assign(socket, :preview, if(preview == socket.assigns.settings, do: nil, else: preview))}
  end

  def handle_event("themes_preview", _params, socket), do: {:noreply, socket}

  def handle_event("themes_restore", params, socket) do
    settings = ThemePreview.from_params(params)

    {:noreply,
     socket
     |> assign(settings: settings, preview: nil, history: [], future: [])
     |> push_apply()}
  end

  def handle_event("themes_undo", _params, socket) do
    case socket.assigns.history do
      [previous | rest] ->
        {:noreply,
         socket
         |> assign(
           settings: previous,
           preview: nil,
           history: rest,
           future: [socket.assigns.settings | socket.assigns.future]
         )
         |> push_apply()}

      [] ->
        {:noreply, socket}
    end
  end

  def handle_event("themes_redo", _params, socket) do
    case socket.assigns.future do
      [next | rest] ->
        {:noreply,
         socket
         |> assign(
           settings: next,
           preview: nil,
           history: [socket.assigns.settings | socket.assigns.history],
           future: rest
         )
         |> push_apply()}

      [] ->
        {:noreply, socket}
    end
  end

  def handle_event("themes_reset", _params, socket) do
    if socket.assigns.settings == ThemePreview.defaults() do
      {:noreply, socket}
    else
      {:noreply,
       socket
       |> assign(
         settings: ThemePreview.defaults(),
         preview: nil,
         history: [socket.assigns.settings | socket.assigns.history],
         future: []
       )
       |> push_apply()}
    end
  end

  def handle_event("themes_randomize", _params, socket) do
    {:noreply,
     socket
     |> assign(
       settings: random_settings(socket.assigns.settings),
       preview: nil,
       history: [socket.assigns.settings | socket.assigns.history],
       future: []
     )
     |> push_apply()}
  end

  defp field_for_id("themes-theme"), do: :theme
  defp field_for_id("themes-scheme"), do: :scheme
  defp field_for_id("themes-icon-set"), do: :icon_set
  defp field_for_id("themes-radius"), do: :radius
  defp field_for_id("themes-size"), do: :size
  defp field_for_id("themes-button-variant"), do: :button_variant
  defp field_for_id("themes-button-depth"), do: :button_depth
  defp field_for_id("themes-card-variant"), do: :card_variant
  defp field_for_id("themes-card-depth"), do: :card_depth
  defp field_for_id("themes-input-variant"), do: :input_variant
  defp field_for_id("themes-primary"), do: :primary
  defp field_for_id("themes-neutral"), do: :neutral
  defp field_for_id("themes-success"), do: :success
  defp field_for_id("themes-info"), do: :info
  defp field_for_id("themes-warning"), do: :warning
  defp field_for_id("themes-danger"), do: :danger
  defp field_for_id("themes-body-font"), do: :body_font
  defp field_for_id("themes-heading-font"), do: :heading_font
  defp field_for_id("themes-code-font"), do: :code_font
  defp field_for_id(_id), do: nil

  defp put_setting(socket, field, value) do
    settings = socket.assigns.settings
    socket = assign(socket, :preview, nil)

    if ThemePreview.valid_value?(field, value) and Map.get(settings, field) != value do
      socket
      |> assign(
        settings: Map.put(settings, field, value),
        history: [settings | socket.assigns.history],
        future: []
      )
      |> push_apply()
    else
      socket
    end
  end

  defp push_apply(socket), do: push_event(socket, "themes_apply", socket.assigns.settings)

  defp random_settings(current) do
    Map.merge(current, %{
      theme: current.theme,
      icon_set: random_option(@icon_sets, current.icon_set),
      radius: random_option(@radius_options, current.radius),
      size: random_option(@size_options, current.size),
      button_variant: random_option(@button_variant_options, current.button_variant),
      card_variant: random_option(@card_variant_options, current.card_variant),
      input_variant: random_option(@input_variant_options, current.input_variant),
      primary: random_option(ThemePreview.color_options(:primary), current.primary),
      neutral: random_option(ThemePreview.color_options(:neutral), current.neutral)
    })
  end

  defp random_option(options, current) do
    choices = options |> Enum.map(& &1.value) |> Enum.reject(&(&1 == current))

    Enum.random(if choices == [], do: Enum.map(options, & &1.value), else: choices)
  end

  defp share_base(%URI{} = host_uri) do
    URI.to_string(%{host_uri | path: "/themes", query: nil, fragment: nil})
  end

  defp share_base(_host_uri), do: url(~p"/themes")

  defp share_url(settings, share_base) do
    "#{share_base}?preset=#{FlintUI.Preset.encode(settings)}"
  end

  defp icon_alias(key), do: FlintUI.Icons.icon_name(key)

  defp color_label(groups, field, value) do
    groups
    |> Enum.find(&(&1.field == field))
    |> Map.fetch!(:options)
    |> Enum.find_value(value, &(&1.value == value && &1.label))
  end

  attr :field, :string, required: true
  attr :label, :string, required: true
  slot :inner_block, required: true

  defp setting_row(assigns) do
    ~H"""
    <div
      class="fl-grid fl-items-center fl-gap-sm"
      style="grid-template-columns: 4.5rem minmax(0, 1fr);"
    >
      <.label for={"#{@field}-combobox"} size="sm" class="fl-text-toned">{@label}</.label>
      {render_slot(@inner_block)}
    </div>
    """
  end

  @impl true
  def render(assigns) do
    assigns =
      assigns
      |> assign(:active_settings, assigns.preview || assigns.settings)
      |> assign(:button_depth, (assigns.preview || assigns.settings).button_depth == "true")
      |> assign(:card_depth, (assigns.preview || assigns.settings).card_depth == "true")
      |> assign(:body_font_label, ThemePreview.body_font_label(assigns.settings.body_font))
      |> assign(:share_url, share_url(assigns.settings, assigns.share_base))

    ~H"""
    <script :type={Phoenix.LiveView.ColocatedHook} name=".ThemesPreview">
      export default {
        mounted() {
          const storageKeys = {
            scheme: "phx:scheme",
            theme: "phx:preset",
            icon_set: "phx:icon-set",
            radius: "phx:radius",
            size: "phx:size",
            button_variant: "phx:button-variant",
            button_depth: "phx:button-depth",
            card_variant: "phx:card-variant",
            card_depth: "phx:card-depth",
            input_variant: "phx:input-variant",
            primary: "phx:primary",
            neutral: "phx:neutral",
            success: "phx:success",
            info: "phx:info",
            warning: "phx:warning",
            danger: "phx:danger",
            body_font: "phx:body-font",
            heading_font: "phx:heading-font",
            code_font: "phx:code-font",
          }
          const stored = {}
          for (const [field, key] of Object.entries(storageKeys)) {
            const value = localStorage.getItem(key)
            if (value) stored[field] = value
          }
          const urlSettings = JSON.parse(this.el.dataset.themeUrlSettings)

          this.committed = JSON.parse(this.el.dataset.themeSettings)
          this.preview = null
          this.serverPreview = false
          this.controller = new AbortController()

          this.el.addEventListener(
            "fl:select:highlight",
            (event) => {
              const field = event.target.dataset.themeField
              if (!field || !this.committed) return

              const value = event.detail.value
              if (value == null) {
                this.setPreview(null)
                return
              }

              const candidate = { ...(this.preview || this.committed), [field]: value }
              const unchanged = Object.keys(this.committed).every(
                (key) => candidate[key] === this.committed[key],
              )

              this.setPreview(unchanged ? null : candidate)
            },
            { signal: this.controller.signal },
          )

          this.el.addEventListener(
            "fl:select:close",
            (event) => {
              const field = event.target.dataset.themeField
              const changed = field && event.detail.value !== this.committed[field]

              if (!changed) this.setPreview(null)
              this.releaseIfIdle()
            },
            { signal: this.controller.signal },
          )

          this.el.addEventListener("fl:popover:change", () => this.releaseIfIdle(), {
            signal: this.controller.signal,
          })

          this.handleEvent("themes_apply", (settings) => {
            this.committed = settings
            this.preview = null
            this.serverPreview = false
            this.releaseIfIdle()
            window.dispatchEvent(new CustomEvent("phx:set-theme-preview", { detail: settings }))
          })

          this.pushEvent(
            "themes_restore",
            Object.keys(urlSettings).length > 0 ? urlSettings : stored,
          )
        },
        releaseIfIdle() {
          if (!this.el.querySelector('[data-part="content"][data-state="open"]')) {
            document.documentElement.removeAttribute("data-theme-previewing")
          }
        },
        setPreview(preview) {
          if (preview === this.preview) return

          this.preview = preview
          const active = preview || this.committed
          if (preview) document.documentElement.setAttribute("data-theme-previewing", "")

          const serverFields = [
            "size",
            "button_variant",
            "button_depth",
            "card_variant",
            "card_depth",
            "input_variant",
          ]
          const needsServer = serverFields.some((field) => active[field] !== this.committed[field])

          if (needsServer || this.serverPreview) {
            this.pushEvent("themes_preview", needsServer ? active : this.committed)
          }

          this.serverPreview = needsServer
          window.dispatchEvent(
            new CustomEvent("phx:preview-theme", { detail: active }),
          )
        },
        destroyed() {
          this.controller.abort()
        }
      }
    </script>

    <.container class="fl-flex fl-flex-col" style="block-size: calc(100dvh - var(--fl-spacing-md));">
      <Layouts.site_header surface="transparent" outline={false} container={false}>
        <:actions>
          <.button
            id="themes-get-code"
            size="sm"
            variant="surface"
            icon={icon_alias(:copy)}
            phx-click={FlintUI.open_modal("themes-code-modal")}
          >
            Get Code
          </.button>
        </:actions>
      </Layouts.site_header>

      <main class="fl-flex fl-flex-1 fl-flex-col fl-min-h-0">
        <div
          id="theme-preview"
          class="fl-border fl-border-subtle fl-rounded-xl fl-overflow-hidden fl-flex fl-flex-1 fl-flex-col fl-min-h-0"
        >
          <.group
            id="theme-preview-bar"
            label="Theme preview controls"
            phx-hook=".ThemesPreview"
            data-theme-settings={JSON.encode!(@settings)}
            data-theme-url-settings={JSON.encode!(@url_settings)}
            class="fl-w-full fl-flex fl-flex-wrap fl-items-center fl-justify-between fl-gap-md fl-border-b fl-border-default fl-bg-surface fl-px-lg fl-py-sm fl-shrink-0"
            style="min-block-size: 3.125rem;"
          >
            <%!-- Left --%>
            <div class="fl-flex fl-flex-wrap fl-items-center fl-gap-sm">
              <.group>
                <.button
                  icon={icon_alias(:undo)}
                  aria-label="Undo"
                  square
                  size="sm"
                  depth={@button_depth}
                  phx-click="themes_undo"
                  disabled={@history == []}
                />
                <.button
                  icon={icon_alias(:redo)}
                  aria-label="Redo"
                  square
                  size="sm"
                  depth={@button_depth}
                  phx-click="themes_redo"
                  disabled={@future == []}
                />
                <.button
                  icon={icon_alias(:reset)}
                  aria-label="Reset"
                  square
                  size="sm"
                  depth={@button_depth}
                  phx-click="themes_reset"
                  disabled={@settings == ThemePreview.defaults()}
                />
                <.button
                  icon={icon_alias(:randomize)}
                  aria-label="Randomize"
                  square
                  size="sm"
                  depth={@button_depth}
                  phx-click="themes_randomize"
                />
              </.group>
            </div>

            <%!-- Right --%>
            <div class="fl-flex fl-flex-wrap fl-items-center fl-gap-sm">
              <.select
                id="themes-theme"
                name="theme"
                aria-label="Theme"
                data-theme-field="theme"
                class="fl-w-40"
                size="sm"
                value={@settings.theme}
                options={@theme_options}
                on_change="themes_setting"
              />

              <.popover
                id="themes-colors"
                aria_label="Colors"
                style="--fl-popover-max-width: min(16rem, calc(100vw - 1rem));"
              >
                <.button
                  variant="surface"
                  class="fl-w-44 fl-gap-sm"
                  justify="between"
                  aria-label="Colors"
                  size="sm"
                  depth={@button_depth}
                  trigger
                >
                  <span class="fl-inline-flex fl-min-w-0 fl-items-center fl-gap-sm">
                    <span class="fl-inline-flex fl-shrink-0 fl-items-center fl-gap-xs">
                      <span
                        class="fl-size-2 fl-rounded-full"
                        style={"background: #{ThemePreview.swatch(:primary, @settings.primary)}"}
                      />
                      <span
                        class="fl-size-2 fl-rounded-full"
                        style={"background: #{ThemePreview.swatch(:neutral, @settings.neutral)}"}
                      />
                    </span>
                    <span class="fl-truncate">
                      {color_label(@color_groups, :primary, @settings.primary)}, {color_label(
                        @color_groups,
                        :neutral,
                        @settings.neutral
                      )}
                    </span>
                  </span>
                </.button>

                <:content>
                  <div
                    class="fl-flex fl-flex-col fl-gap-md"
                    style="inline-size: calc(min(16rem, calc(100vw - 1rem)) - var(--fl-spacing-md) * 2);"
                  >
                    <.setting_row
                      :for={color <- @color_groups}
                      field={"themes-#{color.field}"}
                      label={color.label}
                    >
                      <.select
                        id={"themes-#{color.field}"}
                        name={Atom.to_string(color.field)}
                        aria-label={"#{color.label} color"}
                        data-theme-field={Atom.to_string(color.field)}
                        size="sm"
                        value={Map.get(@settings, color.field)}
                        options={color.options}
                        on_change="themes_setting"
                      >
                        <:toggle_label :let={option}>
                          <span class="fl-inline-flex fl-items-center fl-gap-sm">
                            <span
                              class="fl-size-2 fl-rounded-full fl-shrink-0"
                              style={"background: #{ThemePreview.swatch(color.field, option.value)}"}
                            />
                            {option.label}
                          </span>
                        </:toggle_label>

                        <:option :let={option}>
                          <span class="fl-inline-flex fl-items-center fl-gap-sm">
                            <span
                              class="fl-size-2 fl-rounded-full fl-shrink-0"
                              style={"background: #{ThemePreview.swatch(color.field, option.value)}"}
                            />
                            {option.label}
                          </span>
                        </:option>
                      </.select>
                    </.setting_row>
                  </div>
                </:content>
              </.popover>

              <.select
                id="themes-radius"
                name="radius"
                aria-label="Theme radius"
                data-theme-field="radius"
                class="fl-w-36"
                size="sm"
                value={@settings.radius}
                options={@radius_options}
                on_change="themes_setting"
              >
                <:toggle_label :let={option}>
                  <span class="fl-inline-flex fl-items-center fl-gap-sm">
                    <.icon name={icon_alias(:radius)} class="fl-text-muted" />
                    {option.label}
                  </span>
                </:toggle_label>
              </.select>

              <%!-- Icons --%>
              <.select
                id="themes-icon-set"
                name="icon_set"
                aria-label="Icon set"
                data-theme-field="icon_set"
                class="fl-w-40"
                size="sm"
                value={@settings.icon_set}
                options={@icon_sets}
                on_change="themes_setting"
              >
                <:toggle_label :let={option}>
                  <span class="fl-inline-flex fl-items-center fl-gap-sm">
                    <.icon
                      name={Enum.find_value(@icon_sets, &(&1.value == option.value && &1.icon))}
                      class="fl-text-muted"
                    />
                    {option.label}
                  </span>
                </:toggle_label>

                <:option :let={option}>
                  <span class="fl-inline-flex fl-items-center fl-gap-sm">
                    <.icon
                      name={Enum.find_value(@icon_sets, &(&1.value == option.value && &1.icon))}
                      class="fl-text-muted"
                    />
                    {option.label}
                  </span>
                </:option>
              </.select>

              <%!-- Typography --%>
              <.popover
                id="themes-typography"
                aria_label="Typography"
                style="--fl-popover-max-width: min(19rem, calc(100vw - 1rem));"
              >
                <.button
                  variant="surface"
                  class="fl-w-44"
                  justify="between"
                  aria-label={"Typography, #{@body_font_label}"}
                  size="sm"
                  depth={@button_depth}
                  trigger
                >
                  <span class="fl-inline-flex fl-min-w-0 fl-flex-1 fl-items-center fl-gap-sm fl-text-left">
                    <.icon name={icon_alias(:typography)} />
                    <span class="fl-min-w-0 fl-flex-1 fl-truncate">
                      {@body_font_label}
                    </span>
                  </span>
                </.button>

                <:content>
                  <div
                    class="fl-flex fl-flex-col fl-gap-md"
                    style="inline-size: calc(min(19rem, calc(100vw - 1rem)) - var(--fl-spacing-md) * 2);"
                  >
                    <.setting_row field="themes-body-font" label="Body">
                      <.select
                        id="themes-body-font"
                        name="body_font"
                        aria-label="Body font"
                        data-theme-field="body_font"
                        size="sm"
                        value={@settings.body_font}
                        options={@body_font_options}
                        on_change="themes_setting"
                      />
                    </.setting_row>

                    <.setting_row field="themes-heading-font" label="Headings">
                      <.select
                        id="themes-heading-font"
                        name="heading_font"
                        aria-label="Heading font"
                        data-theme-field="heading_font"
                        size="sm"
                        value={@settings.heading_font}
                        options={@heading_font_options}
                        on_change="themes_setting"
                      />
                    </.setting_row>

                    <.setting_row field="themes-code-font" label="Code">
                      <.select
                        id="themes-code-font"
                        name="code_font"
                        aria-label="Code font"
                        data-theme-field="code_font"
                        size="sm"
                        value={@settings.code_font}
                        options={@code_font_options}
                        on_change="themes_setting"
                      />
                    </.setting_row>
                  </div>
                </:content>
              </.popover>

              <%!-- Components --%>
              <.popover
                id="themes-components"
                aria_label="Component Settings"
                style="--fl-popover-max-width: min(16rem, calc(100vw - 1rem));"
              >
                <.button
                  variant="surface"
                  class="fl-w-40"
                  justify="between"
                  aria-label="Component Settings"
                  size="sm"
                  depth={@button_depth}
                  trigger
                >
                  <span class="fl-inline-flex fl-min-w-0 fl-items-center fl-gap-sm fl-text-left">
                    <.icon name={icon_alias(:settings)} />
                    <span class="fl-truncate">Components</span>
                  </span>
                </.button>

                <:content>
                  <div
                    class="fl-flex fl-flex-col fl-gap-md"
                    style="inline-size: calc(min(16rem, calc(100vw - 1rem)) - var(--fl-spacing-md) * 2);"
                  >
                    <div class="fl-flex fl-flex-col fl-gap-xs">
                      <span class="fl-text-xs fl-font-medium fl-text-default">Global</span>
                      <.setting_row field="themes-size" label="Size">
                        <.select
                          id="themes-size"
                          name="size"
                          aria-label="Global size"
                          data-theme-field="size"
                          size="sm"
                          value={@settings.size}
                          options={@size_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                    </div>

                    <.separator bleed />

                    <div class="fl-flex fl-flex-col fl-gap-xs">
                      <span class="fl-text-xs fl-font-medium fl-text-default">Buttons</span>
                      <.setting_row field="themes-button-variant" label="Variant">
                        <.select
                          id="themes-button-variant"
                          name="button_variant"
                          aria-label="Default button variant"
                          data-theme-field="button_variant"
                          size="sm"
                          value={@settings.button_variant}
                          options={@button_variant_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                      <.setting_row field="themes-button-depth" label="Depth">
                        <.select
                          id="themes-button-depth"
                          name="button_depth"
                          aria-label="Default button depth"
                          data-theme-field="button_depth"
                          size="sm"
                          value={@settings.button_depth}
                          options={@depth_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                    </div>

                    <.separator bleed />

                    <div class="fl-flex fl-flex-col fl-gap-xs">
                      <span class="fl-text-xs fl-font-medium fl-text-default">Cards</span>
                      <.setting_row field="themes-card-variant" label="Variant">
                        <.select
                          id="themes-card-variant"
                          name="card_variant"
                          aria-label="Default card variant"
                          data-theme-field="card_variant"
                          size="sm"
                          value={@settings.card_variant}
                          options={@card_variant_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                      <.setting_row field="themes-card-depth" label="Depth">
                        <.select
                          id="themes-card-depth"
                          name="card_depth"
                          aria-label="Default card depth"
                          data-theme-field="card_depth"
                          size="sm"
                          value={@settings.card_depth}
                          options={@depth_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                    </div>

                    <.separator bleed />

                    <div class="fl-flex fl-flex-col fl-gap-xs">
                      <span class="fl-text-xs fl-font-medium fl-text-default">Inputs</span>
                      <.setting_row field="themes-input-variant" label="Variant">
                        <.select
                          id="themes-input-variant"
                          name="input_variant"
                          aria-label="Default input variant"
                          data-theme-field="input_variant"
                          size="sm"
                          value={@settings.input_variant}
                          options={@input_variant_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                    </div>
                  </div>
                </:content>
              </.popover>

              <%!-- Color Scheme --%>
              <.toggle_group
                id="themes-scheme"
                name="scheme"
                label="Color scheme"
                value={@settings.scheme}
                on_change="themes_setting"
                active_variant="subtle"
                surface="transparent"
                square
                size="sm"
              >
                <:toggle
                  :for={option <- @scheme_options}
                  value={option.value}
                  icon={icon_alias(option.icon)}
                  aria_label={option.label}
                />
              </.toggle_group>
            </div>
          </.group>

          <div
            id="theme-preview-scroller"
            class="fl-flex-1 fl-min-h-0 fl-overflow-x-auto fl-overflow-y-hidden"
          >
            <div
              id="theme-preview-viewport"
              class="fl-overflow-x-hidden fl-overflow-y-auto"
              style="block-size: 100%; scrollbar-width: none;"
            >
              <div id="kitchen-sink" class="fl-grid fl-p-lg">
                <%!-- Column 1 --%>
                <div class="fl-flex fl-flex-col fl-gap-lg">
                  <.card
                    variant={@active_settings.card_variant}
                    depth={@card_depth}
                    footer_layout="stack"
                  >
                    <.field_group legend="Payment Method" description="Post-Quantum secured!">
                      <.input
                        name="name"
                        label="Name"
                        placeholder="Jack Shephard"
                        variant={@active_settings.input_variant}
                        size={@active_settings.size}
                      >
                        <:inner_prefix><.icon name={icon_alias(:user)} /></:inner_prefix>
                      </.input>
                      <.input
                        name="car"
                        label="Card Number"
                        placeholder="4 8 15 16 23 42"
                        help="Enter your lost card number"
                        variant={@active_settings.input_variant}
                        size={@active_settings.size}
                      >
                        <:inner_prefix><.icon name={icon_alias(:card)} /></:inner_prefix>
                      </.input>
                    </.field_group>

                    <:footer_actions>
                      <.button
                        variant="soft"
                        size={@active_settings.size}
                        depth={@button_depth}
                      >
                        Cancel
                      </.button>
                      <.button
                        variant={@active_settings.button_variant}
                        size={@active_settings.size}
                        depth={@button_depth}
                      >
                        Submit
                      </.button>
                    </:footer_actions>
                  </.card>

                  <.card
                    variant={@active_settings.card_variant}
                    depth={@card_depth}
                    class="fl-flex fl-flex-col fl-items-center fl-text-center"
                  >
                    <:header>
                      <.icon
                        name={icon_alias(:key)}
                        variant="soft"
                        shape="circle"
                        color="primary"
                        size="20"
                      />
                      <h3 class="fl-mt-md fl-text-md">Verify your account</h3>
                      <p class="fl-text-muted fl-text-sm">Enter the 6-digit code we sent you.</p>
                    </:header>

                    <.pin_input
                      id="very-secret-pin"
                      name="secret-code"
                      aria-label="Six-digit code"
                      value="481"
                      length={6}
                      size="sm"
                      variant={@active_settings.input_variant}
                    />
                    <p class="fl-mt-md fl-text-sm fl-text-muted">
                      Didn't receive a code? <span class="fl-text-primary">Resend</span>.
                    </p>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Loading the Hatch</:title>
                    <:description>Give it a minute or 108!</:description>

                    <.stack gap="sm">
                      <.cluster gap="sm">
                        <.loading
                          variant="dots-bounce"
                          color="primary"
                          label="Loading the manifest"
                        />
                        <.loading_text text="Decrypting the manifest..." variant="shimmer" />
                      </.cluster>
                      <.skeleton class="fl-h-4 fl-w-full" />
                      <.skeleton class="fl-h-4 fl-w-44" />
                    </.stack>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <.stack gap="sm">
                      <div class="fl-cluster">
                        <.icon name="lucide-pi" size="18" class="fl-text-primary" />
                        <.heading as="h3" size="xl">The Constant</.heading>
                      </div>
                      <.text size="sm" color="toned">
                        See ya in another life brotha.
                      </.text>
                      <.text as="code" size="sm" color="highlighted">
                        const countdown = 108;
                      </.text>
                    </.stack>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Survivors</:title>
                    <:description>Everyone who made</:description>
                    <:header_actions>
                      <.badge size={@active_settings.size}>11</.badge>
                    </:header_actions>

                    <.cluster gap="sm">
                      <.avatar_group label="Some survivors" size="sm" ring>
                        <.avatar alt="Kate Austen" color="rose" />
                        <.avatar alt="James Ford" color="purple" />
                        <.avatar alt="Hugo Reyes" color="indigo" />
                        <.avatar alt="Desmond Hume" color="cyan" />
                        <.avatar alt="Claire Littleton" color="emerald" />
                        <.avatar alt="Richard Alpert" color="amber" />
                        <.avatar alt="Benjamin Linus" color="red" />
                        <.avatar text="+4" alt="4 more survivors" color="gray" class="fl-opacity-75" />
                      </.avatar_group>
                    </.cluster>
                  </.card>
                </div>

                <%!-- Column 2 --%>
                <div class="fl-flex fl-flex-col fl-gap-lg">
                  <.card
                    id="themes-island"
                    variant={@active_settings.card_variant}
                    depth={@card_depth}
                    body="seamless"
                    padded={false}
                    spacing="sm"
                  >
                    <:section>
                      <img
                        src="https://images.unsplash.com/photo-1688523767382-4f6ca765393c?auto=format&fit=crop&w=800&q=80"
                        alt="A forested island at sunset"
                        class="fl-block fl-w-full fl-aspect-video fl-object-cover"
                        loading="lazy"
                        decoding="async"
                      />
                    </:section>

                    <:section padded>
                      <div class="fl-flex fl-items-center fl-justify-between fl-gap-md">
                        <.heading as="h4" class="fl-text-sm fl-font-medium">
                          Island Challenge
                        </.heading>
                        <div class="fl-flex fl-items-center fl-gap-sm">
                          <span class="fl-text-xs fl-text-muted">42% Complete</span>
                          <.progress_ring value="42" size={16} label="Challenge Progress" />
                        </div>
                      </div>

                      <p class="fl-mt-md fl-text-sm fl-text-toned">
                        A doctor playing golf. Whoo, boy howdy! Now I've heard everything. What's next? A cop eating a doughnut?
                      </p>
                    </:section>

                    <:section padded divided>
                      <.data_list
                        orientation="horizontal"
                        gap="lg"
                        justify="between"
                        align="center"
                        size="sm"
                      >
                        <.data_list_item
                          :for={
                            item <- [
                              {"Distance", "48.15 km"},
                              {"Runs", "16"},
                              {"Score", "62/100"}
                            ]
                          }
                          orientation="vertical"
                        >
                          <.data_list_item_label class="fl-text-xs">
                            {elem(item, 0)}
                          </.data_list_item_label>
                          <.data_list_item_value>
                            {elem(item, 1)}
                          </.data_list_item_value>
                        </.data_list_item>
                      </.data_list>
                    </:section>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Countries by number of Islands</:title>
                    <:description>Or "Places where you can get LOST"</:description>

                    <div class="fl-mb-sm fl-flex fl-items-center fl-justify-between fl-gap-md">
                      <span class="fl-font-medium fl-text-sm">Countries</span>
                      <span class="fl-font-medium fl-text-sm fl-text-muted"># Islands</span>
                    </div>

                    <.data_list divided size={@active_settings.size}>
                      <.data_list_item :for={item <- @country_islands} class="fl-items-center">
                        <.data_list_item_label class="fl-cluster fl-gap-sm fl-flex-nowrap fl-text-default">
                          <.flag
                            code={item.code}
                            class="fl-w-5 fl-shrink-0"
                            overlay="wave"
                            border
                            shadow
                          />
                          <span class="fl-text-sm">{item.name}</span>
                        </.data_list_item_label>
                        <.data_list_item_value class="fl-text-toned fl-text-right">
                          <.number value={item.islands} class="fl-text-sm" />
                        </.data_list_item_value>
                      </.data_list_item>
                    </.data_list>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <.empty
                      icon={icon_alias(:inbox)}
                      title="Inbox Zero"
                      description="You've done it Champion, you have won at life!"
                      size="sm"
                    >
                      <:actions>
                        <.button
                          variant={@active_settings.button_variant}
                          depth={@button_depth}
                          size={@active_settings.size}
                          icon={icon_alias(:reload)}
                        >
                          Refresh
                        </.button>
                      </:actions>
                    </.empty>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Frequently Asked Questions</:title>
                    <:description>The Island Edition</:description>

                    <.accordion id="themes-island-faq" variant="separated">
                      <.accordion_item id="themes-faq-island" label="Who built the stations?" expanded>
                        <:panel class="fl-text-sm">
                          The DHARMA Initiative.
                        </:panel>
                      </.accordion_item>
                      <.accordion_item id="themes-faq-smoke" label="What is the smoke monster?">
                        <:panel class="fl-text-sm">
                          The security system. Do not ask it for directions.
                        </:panel>
                      </.accordion_item>
                      <.accordion_item id="themes-faq-rescue" label="Will they ever be rescued?">
                        <:panel class="fl-text-sm">
                          Just one more flashback...
                        </:panel>
                      </.accordion_item>
                    </.accordion>
                  </.card>
                </div>

                <%!-- Column 3 --%>
                <div class="fl-flex fl-flex-col fl-gap-lg">
                  <.card
                    variant={@active_settings.card_variant}
                    depth={@card_depth}
                    title_position="end"
                  >
                    <:description>Getaway Expenses</:description>
                    <:title>
                      <.number value={481} format="currency" currency="EUR" size="4xl" />
                    </:title>

                    <:header>
                      <.badge variant="dot" color="warning" pill size={@active_settings.size}>
                        Pending
                      </.badge>
                    </:header>

                    <:footer>
                      <p class="fl-text-muted fl-text-sm">
                        Expenses can only be claimed between
                        <.date
                          value={~D[2004-09-22]}
                          format="medium"
                          class="fl-text-default fl-font-medium"
                        /> and
                        <.date
                          value={~D[2009-02-18]}
                          format="medium"
                          class="fl-text-default fl-font-medium"
                        />.
                      </p>
                    </:footer>

                    <.item_group attached>
                      <.item variant="soft" outline={false}>
                        <div class="fl-flex fl-items-center fl-justify-between">
                          <span class="">Ajira Flight 316</span>
                          <.number
                            value={815}
                            size="sm"
                            format="currency"
                            currency="EUR"
                            class="fl-text-highlighted"
                          />
                        </div>
                      </.item>
                      <.item variant="soft" outline={false}>
                        <div class="fl-flex fl-items-center fl-justify-between">
                          <span class="">Locke's Coffin</span>
                          <.number
                            value={2342}
                            size="sm"
                            format="currency"
                            currency="EUR"
                            class="fl-text-highlighted"
                          />
                        </div>
                      </.item>
                      <.separator />
                      <.item variant="soft" outline={false}>
                        <div class="fl-flex fl-items-center fl-justify-between">
                          <span class="fl-font-medium fl-text-default">Total</span>
                          <span class="fl-font-medium fl-text-highlighted">Priceless</span>
                        </div>
                      </.item>
                    </.item_group>
                  </.card>

                  <.card
                    variant={@active_settings.card_variant}
                    depth={@card_depth}
                    footer_layout="between"
                  >
                    <:title>Notification Preferences</:title>
                    <:description>How you want to be notified</:description>
                    <:header_actions><.close_button size={@active_settings.size} /></:header_actions>

                    <.field_group>
                      <.switch
                        name="email"
                        label="Email"
                        description="Non-marketing emails from us"
                        control_position="end"
                        checked
                        size={@active_settings.size}
                      />
                      <.switch
                        name="messages"
                        label="Messages"
                        description="Direct messages from users"
                        control_position="end"
                        size={@active_settings.size}
                      />
                      <.separator />
                    </.field_group>

                    <:footer_actions>
                      <.button
                        variant={@active_settings.button_variant}
                        size={@active_settings.size}
                        depth={@button_depth}
                      >
                        Reset
                      </.button>
                      <.button
                        variant={@active_settings.button_variant}
                        depth={@button_depth}
                        size={@active_settings.size}
                        color="primary"
                      >
                        Save
                      </.button>
                    </:footer_actions>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Upcoming</:title>
                    <:description>Your Rent is Due!</:description>
                    <div class="fl-flex fl-items-center fl-justify-center">
                      <.calendar size="fluid" value={Date.utc_today()} />
                    </div>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Previously on Lost</:title>
                    <:description>Every event that mattered, in order.</:description>

                    <.timeline size={@active_settings.size}>
                      <.timeline_item state="completed" icon="lucide-plane">
                        <:time>Day 1</:time>
                        <:title>Oceanic 815</:title>
                        <:description>
                          The plane crashed on an island.
                        </:description>
                      </.timeline_item>
                      <.timeline_item state="current" icon="lucide-key">
                        <:time>Day 44</:time>
                        <:title>The hatch is opened</:title>
                        <:description>The countdown starts.</:description>
                      </.timeline_item>
                      <.timeline_item state="upcoming" icon="lucide-power">
                        <:time>Day 108</:time>
                        <:title>The button must be pushed</:title>
                        <:description>
                          The crash was
                          <.relative_time
                            at={~U[2004-09-22 08:00:00Z]}
                            now={~U[2004-10-08 08:00:00Z]}
                          />.
                        </:description>
                      </.timeline_item>
                    </.timeline>
                  </.card>
                </div>

                <%!-- Column 4 --%>
                <div class="fl-flex fl-flex-col fl-gap-lg">
                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Island Rations</:title>
                    <:description>Until rescue arrives</:description>

                    <.progress_group
                      label="Supplies"
                      max={100}
                      show_status
                      size={@active_settings.size}
                    >
                      <:segment label="Water" value={68} color="blue" />
                      <:segment label="Food" value={41} color="amber" />
                      <:segment label="Medicine" value={12} color="rose" />
                    </.progress_group>
                  </.card>

                  <.card
                    variant={@active_settings.card_variant}
                    depth={@card_depth}
                    body="separated-footer"
                  >
                    <:title>Transfer Money</:title>
                    <:description>Transfer funds between accounts</:description>

                    <.field_group>
                      <.number_input
                        id="transfer-funds"
                        name="amount"
                        value="1516.23"
                        label="Amount"
                        hint="Max. 10K"
                        min={0}
                        max={10_000}
                        select_on_focus
                        format="currency"
                        currency="EUR"
                        locale="pt-PT"
                        color="primary"
                        variant={@active_settings.input_variant}
                        size={@active_settings.size}
                      />
                      <.select
                        id="transfer-funds-from"
                        label="From"
                        options={[
                          %{value: "jack", label: "Jack Shephard • 4815"},
                          %{value: "sun", label: "Sun-Hwa Kwon • 2342"},
                          %{value: "hugo", label: "Hugo Reyes • 5123"},
                          %{value: "sayid", label: "Sayid Jarrah • 8151"}
                        ]}
                        value="jack"
                        align_item_with_trigger
                        variant={@active_settings.input_variant}
                        size={@active_settings.size}
                      />

                      <.select
                        id="transfer-funds-to"
                        label="To"
                        options={[
                          %{value: "kate", label: "Kate Austen • 1516"},
                          %{value: "locke", label: "John Locke • 4248"},
                          %{value: "jin", label: "Jin-Soo Kwon • 1623"}
                        ]}
                        value="kate"
                        align_item_with_trigger
                        variant={@active_settings.input_variant}
                        size={@active_settings.size}
                      />

                      <.button
                        variant={@active_settings.button_variant}
                        depth={@button_depth}
                        size={@active_settings.size}
                        color="primary"
                      >
                        Confirm
                      </.button>
                    </.field_group>

                    <:footer>
                      <div class="fl-flex fl-flex-col fl-gap-sm">
                        <div class="fl-flex fl-justify-between fl-gap-md">
                          <span class="fl-text-muted fl-text-sm">Transaction Fee</span>
                          <.number value="42" class="fl-text-sm" format="currency" currency="EUR" />
                        </div>
                        <div class="fl-flex fl-justify-between fl-gap-md">
                          <span class="fl-text-muted fl-text-sm">Total</span>
                          <.number
                            value="1558.23"
                            class="fl-text-sm"
                            format="currency"
                            currency="EUR"
                          />
                        </div>
                      </div>
                    </:footer>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Station Status</:title>

                    <.select
                      id="hatch-status"
                      options={@status}
                      value="operational"
                      align_item_with_trigger
                      label="Status"
                      hint="Swan"
                      variant={@active_settings.input_variant}
                      size={@active_settings.size}
                    >
                      <:toggle_label :let={option}>
                        <span class="fl-inline-flex fl-items-center fl-gap-sm">
                          <span class={[
                            "fl-size-2 fl-rounded-full",
                            option.value == "undefined" && "fl-bg-info",
                            option.value == "operational" && "fl-bg-success",
                            option.value == "malfunction" && "fl-bg-warning",
                            option.value == "critical" && "fl-bg-danger",
                            option.value == "destroyed" && "fl-bg-gray-400"
                          ]} />
                          {option.label}
                        </span>
                      </:toggle_label>

                      <:inner_suffix><.icon name="lucide-chevrons-up-down" /></:inner_suffix>
                    </.select>
                  </.card>

                  <.card
                    id="themes-station-log"
                    variant={@active_settings.card_variant}
                    depth={@card_depth}
                  >
                    <:title>Station Log</:title>
                    <:description>Three stations, one island.</:description>

                    <.tabs
                      id="themes-stations-tabs"
                      value="swan"
                      label="DHARMA stations"
                      variant="segmented"
                      size={@active_settings.size}
                    >
                      <:tab value="swan">Swan</:tab>
                      <:tab value="pearl">Pearl</:tab>
                      <:tab value="orchid">Orchid</:tab>

                      <:panel value="swan">
                        <p class="fl-text-sm fl-text-muted">
                          The Hatch. Push the button every 108 minutes, or the sky turns purple.
                        </p>
                      </:panel>
                      <:panel value="pearl">
                        <p class="fl-text-sm fl-text-muted">
                          The observation station. Someone has been watching the watchers.
                        </p>
                      </:panel>
                      <:panel value="orchid">
                        <p class="fl-text-sm fl-text-muted">
                          The greenhouse. It does not grow plants, it moves time and rabbits.
                        </p>
                      </:panel>
                    </.tabs>
                  </.card>

                  <%!--<.card variant="solid">
                <:title>The Numbers</:title>
                <:description>4, 8, 15, 16, 23, 42. Do not use them in a lottery.</:description>

                <div class="fl-flex fl-flex-col fl-items-center fl-gap-sm">
                  <.progress_ring
                    value={42}
                    max={108}
                    show_status
                    size="lg"
                    color="warning"
                    label="Minutes remaining on the Swan countdown"
                  />
                  <.cluster gap="xs" justify="center">
                    <.kbd>4</.kbd>
                    <.kbd>8</.kbd>
                    <.kbd>15</.kbd>
                    <.kbd>16</.kbd>
                    <.kbd>23</.kbd>
                    <.kbd>42</.kbd>
                  </.cluster>
                  <.cluster gap="sm" justify="center">
                    <.copy_button
                      value="4815162342"
                      text="Copy numbers"
                      size="sm"
                      variant="surface"
                      tooltip
                    />
                    <span class="fl-text-xs fl-text-muted">or press</span>
                    <.kbd size="sm">Enter</.kbd>
                  </.cluster>
                </div>
              </.card> --%>

                  <%!-- <.card variant="solid">
                <:title>The Candidate</:title>
                <:description>Someone has to go back.</:description>

                <.stack gap="md">
                  <.radio_group name="themes_candidate" label="Who goes back?" value="jack">
                    <:radio
                      value="jack"
                      label="Jack Shephard"
                      description="The doctor who fixes everything."
                    />
                    <:radio
                      value="kate"
                      label="Kate Austen"
                      description="She has already been back once."
                    />
                    <:radio
                      value="hugo"
                      label="Hugo Reyes"
                      description="He won the lottery with the numbers."
                    />
                  </.radio_group>

                  <.checkbox
                    name="themes_convinced"
                    label="I believe we have to go back"
                    description="No matter what it costs."
                    checked
                  />

                  <.separator />

                  <.toggle_group name="themes_transport" label="How do we travel?" value="boat">
                    <:toggle value="plane" label="Plane" />
                    <:toggle value="boat" label="Boat" />
                    <:toggle value="freighter" label="Freighter" />
                  </.toggle_group>
                </.stack>
              </.card> --%>

                  <%!-- <.card variant="solid">
                <:title>Island Alerts</:title>
                <:description>What the survivors need to know.</:description>

                <.stack gap="sm">
                  <.alert intent="info" title="The Others are on the move" show_close>
                    They were spotted near the Tempest.
                  </.alert>
                  <.alert
                    intent="warning"
                    variant="outline"
                    title="The hatch needs a fresh code"
                    show_close
                  >
                    Enter the numbers before the timer runs out.
                    <:actions>
                      <.button size="sm" variant="subtle" color="warning">Sound the alarm</.button>
                    </:actions>
                  </.alert>
                  <.alert intent="danger" variant="solid" title="Smoke monster sighting">
                    Stay out of the jungle after dark.
                  </.alert>
                </.stack>
              </.card> --%>

                  <%!-- <.card variant="solid">
                <:title>Supply Drop</:title>
                <:description>Send the map and a message to the mainland.</:description>

                <.form
                  for={%{}}
                  as={:themes_drop}
                  id="themes-drop-form"
                  phx-change="themes_upload_validate"
                  phx-submit="themes_upload_save"
                >
                  <.field_group legend="Drop details" description="One file, up to 5 MB.">
                    <.file_upload
                      id="themes-island-map"
                      upload={@uploads.island_map}
                      label="Island map"
                    />
                    <.textarea
                      id="themes-message"
                      name="message"
                      label="Message"
                      placeholder="We have to go back."
                      rows="3"
                    />
                  </.field_group>

                  <div class="fl-mt-md fl-flex fl-justify-end">
                    <.button type="submit" variant="solid" color="primary">Send</.button>
                  </div>
                </.form>
              </.card> --%>
                </div>
              </div>
            </div>
          </div>

          <%!-- <.modal id="themes-hatch-modal">
            <:title>Push the button?</:title>
            <:description>The Swan will flood if the timer reaches zero.</:description>

            <p class="fl-text-sm fl-text-muted">
              Pressing the button resets the countdown to 108 minutes. There is no undo.
            </p>

            <:footer>
              <.button phx-click={FlintUI.close_modal("themes-hatch-modal")}>Not yet</.button>
              <.button
                variant="solid"
                color="primary"
                phx-click={FlintUI.close_modal("themes-hatch-modal")}
              >
                Push it
              </.button>
            </:footer>
          </.modal> --%>

          <%!-- <.drawer id="themes-station-drawer" side="end" size="sm" inset>
            <:title>The Swan</:title>
            <:description>Station 3 · The Hatch</:description>

            <.stack gap="sm">
              <.badge variant="soft" color="warning" pill>Quarantine</.badge>
              <.text size="sm" color="muted">
                The station's purpose is to study the island's electromagnetic properties.
              </.text>
            </.stack>

            <:footer>
              <.button phx-click={FlintUI.close_drawer("themes-station-drawer")}>Close</.button>
            </:footer>
          </.drawer> --%>

          <%!-- <.toaster id="themes-toaster" position="bottom-end">
            <:template id="themes-pushed-toast">
              <.toast
                id="themes-pushed-toast-item"
                intent="success"
                title="The button was pushed"
                duration={3_000}
              >
                The countdown is back to 108 minutes.
              </.toast>
            </:template>
          </.toaster> --%>
        </div>
      </main>

      <.modal id="themes-code-modal" size="lg">
        <:title>Get preset code</:title>
        <:description>Share this URL to restore this preset in the theme builder.</:description>

        <.textarea
          id="themes-code-url"
          name="theme_url"
          label="Preset URL"
          value={@share_url}
          readonly
          autogrow
          resize="none"
          size="sm"
          class="fl-font-mono"
        />

        <:footer>
          <.button phx-click={FlintUI.close_modal("themes-code-modal")}>Close</.button>
          <.copy_button
            id="themes-copy-code"
            value={@share_url}
            text="Copy URL"
            variant="solid"
            color="primary"
            success_color="success"
          />
        </:footer>
      </.modal>
    </.container>
    """
  end
end
