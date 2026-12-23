defmodule FlintUIDocsWeb.ThemesLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocs.ThemePreview

  @icon_sets [
    %{value: "lucide", label: "Lucide", icon: "lucide-feather"},
    %{value: "heroicons", label: "Heroicons", icon: "hero-shield-check"},
    %{value: "phosphor", label: "Phosphor", icon: "ph-phosphor-logo-duotone"}
  ]

  # Fixed Lucide glyphs per preset, kept in the LiveView so the JIT scans them.
  @theme_icons %{
    "custom" => "ph-palette-duotone",
    "mocha" => "ph-coffee-duotone",
    "default" => "ph-fire-duotone",
    "mono" => "ph-circle-half-duotone",
    "modern" => "ph-rocket-duotone",
    "paper" => "ph-article-duotone",
    "term" => "ph-terminal-duotone",
    "tide" => "ph-drop-duotone",
    "dusk" => "ph-moon-duotone"
  }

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
    opts = options()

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
        theme_options: theme_options(),
        theme_icons: @theme_icons,
        radius_options: opts.radius,
        scheme_options: opts.scheme,
        color_groups: opts.color_groups,
        size_options: opts.size,
        button_variant_options: opts.button_variant,
        card_variant_options: opts.card_variant,
        input_variant_options: opts.input_variant,
        body_font_options: opts.body_font,
        heading_font_options: opts.heading_font,
        code_font_options: opts.code_font,
        depth_options: opts.depth,
        focus_options: opts.focus,
        focus_color_options: opts.focus_color,
        motion_options: opts.motion,
        surface_light_options: opts.surface_light,
        surface_light_strength_options: opts.surface_light_strength,
        surface_dark_options: opts.surface_dark,
        surface_dark_strength_options: opts.surface_dark_strength,
        type_scale_options: opts.type_scale,
        font_size_options: opts.font_size,
        tracking_options: opts.tracking,
        leading_options: opts.leading,
        elevation_options: opts.elevation,
        palette_options: opts.palette,
        background_light_options: opts.background_light,
        background_dark_options: opts.background_dark,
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
    # Stored settings are sparse: the client does not persist fields that
    # match the active theme preset. Restore them over that preset, not the
    # global defaults, so a refresh round-trips the selected theme.
    settings = ThemePreview.from_params(params, restore_base(params))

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

  # Computed at runtime, not baked into a module attribute: the preset list
  # lives in FlintUI.Theme, which the compiler cannot track through
  # ThemePreview's runtime calls, so a baked list can go stale on reloads.
  defp theme_options do
    Enum.map(ThemePreview.theme_options(), &Map.put(&1, :icon, @theme_icons[&1.value]))
  end

  # All builder option lists, computed at runtime for the same reason:
  # they derive from the FlintUI registries through ThemePreview's runtime
  # calls, which the compiler cannot track across modules.
  defp options do
    %{
      radius: ThemePreview.radius_options(),
      scheme: ThemePreview.scheme_options(),
      color_groups: ThemePreview.color_groups(),
      size: ThemePreview.size_options(),
      button_variant: ThemePreview.button_variant_options(),
      card_variant: ThemePreview.card_variant_options(),
      input_variant: ThemePreview.input_variant_options(),
      body_font: ThemePreview.body_font_options(),
      heading_font: ThemePreview.heading_font_options(),
      code_font: ThemePreview.code_font_options(),
      depth: ThemePreview.depth_options(),
      focus: ThemePreview.field_options(:focus),
      focus_color: ThemePreview.field_options(:focus_color),
      motion: ThemePreview.field_options(:motion),
      surface_light: ThemePreview.field_options(:surface_light),
      surface_light_strength: ThemePreview.field_options(:surface_light_strength),
      surface_dark: ThemePreview.field_options(:surface_dark),
      surface_dark_strength: ThemePreview.field_options(:surface_dark_strength),
      type_scale: ThemePreview.field_options(:type_scale),
      font_size: ThemePreview.field_options(:font_size),
      tracking: ThemePreview.field_options(:tracking),
      leading: ThemePreview.field_options(:leading),
      elevation: ThemePreview.field_options(:elevation),
      palette: ThemePreview.field_options(:palette),
      background_light: ThemePreview.field_options(:background_light),
      background_dark: ThemePreview.field_options(:background_dark)
    }
  end

  defp field_for_id("themes-theme"), do: :theme
  defp field_for_id("themes-scheme"), do: :scheme
  defp field_for_id("themes-icon-set"), do: :icon_set
  defp field_for_id("themes-radius"), do: :radius
  defp field_for_id("themes-size"), do: :size
  defp field_for_id("themes-button-variant"), do: :button_variant
  defp field_for_id("themes-button-depth"), do: :button_depth
  defp field_for_id("themes-button-uppercase"), do: :button_uppercase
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
  defp field_for_id("themes-focus"), do: :focus
  defp field_for_id("themes-focus-color"), do: :focus_color
  defp field_for_id("themes-motion"), do: :motion
  defp field_for_id("themes-surface-light"), do: :surface_light
  defp field_for_id("themes-surface-light-strength"), do: :surface_light_strength
  defp field_for_id("themes-surface-dark"), do: :surface_dark
  defp field_for_id("themes-surface-dark-strength"), do: :surface_dark_strength
  defp field_for_id("themes-type-scale"), do: :type_scale
  defp field_for_id("themes-font-size"), do: :font_size
  defp field_for_id("themes-tracking"), do: :tracking
  defp field_for_id("themes-leading"), do: :leading
  defp field_for_id("themes-elevation"), do: :elevation
  defp field_for_id("themes-palette"), do: :palette
  defp field_for_id("themes-background-light"), do: :background_light
  defp field_for_id("themes-background-dark"), do: :background_dark
  defp field_for_id(_id), do: nil

  # The preset a sparse restored settings map builds on: its own theme's
  # complete settings, or the global defaults when no theme is stored.
  defp restore_base(params) do
    case Map.get(params, "theme") do
      theme when is_binary(theme) -> ThemePreview.theme_settings(theme)
      _ -> ThemePreview.defaults()
    end
  end

  defp put_setting(socket, field, value) do
    settings = socket.assigns.settings
    socket = assign(socket, :preview, nil)

    # For theme presets, compare the full settings against the target preset.
    changed? =
      if field == :theme do
        not matches_preset?(settings, value)
      else
        Map.get(settings, field) != value
      end

    if ThemePreview.valid_value?(field, value) and changed? do
      # A preset is a code, not a delta: selecting one applies its complete
      # settings, resetting every other field to the preset's values.
      # Scheme and icon set are user preferences that persist across presets.
      settings =
        if field == :theme do
          value
          |> ThemePreview.theme_settings()
          |> Map.put(:scheme, settings.scheme)
          |> Map.put(:icon_set, settings.icon_set)
        else
          Map.put(settings, field, value)
        end

      socket
      |> assign(
        settings: settings,
        history: [socket.assigns.settings | socket.assigns.history],
        future: []
      )
      |> push_apply()
    else
      socket
    end
  end

  defp push_apply(socket), do: push_event(socket, "themes_apply", socket.assigns.settings)

  defp random_settings(current) do
    opts = options()

    Map.merge(current, %{
      theme: current.theme,
      icon_set: random_option(@icon_sets, current.icon_set),
      radius: random_option(opts.radius, current.radius),
      size: random_option(opts.size, current.size),
      button_variant: random_option(opts.button_variant, current.button_variant),
      button_uppercase: random_option(opts.depth, current.button_uppercase),
      card_variant: random_option(opts.card_variant, current.card_variant),
      input_variant: random_option(opts.input_variant, current.input_variant),
      primary: random_option(ThemePreview.color_options(:primary), current.primary),
      neutral: random_option(ThemePreview.color_options(:neutral), current.neutral),
      body_font: random_option(opts.body_font, current.body_font),
      heading_font: random_option(opts.heading_font, current.heading_font),
      code_font: random_option(opts.code_font, current.code_font),
      motion: random_option(opts.motion, current.motion),
      surface_light: random_option(opts.surface_light, current.surface_light),
      surface_light_strength:
        random_option(opts.surface_light_strength, current.surface_light_strength),
      surface_dark: random_option(opts.surface_dark, current.surface_dark),
      surface_dark_strength:
        random_option(opts.surface_dark_strength, current.surface_dark_strength),
      type_scale: random_option(opts.type_scale, current.type_scale),
      font_size: random_option(opts.font_size, current.font_size),
      tracking: random_option(opts.tracking, current.tracking),
      leading: random_option(opts.leading, current.leading),
      elevation: random_option(opts.elevation, current.elevation),
      palette: random_option(opts.palette, current.palette),
      background_light: random_option(opts.background_light, current.background_light),
      background_dark: random_option(opts.background_dark, current.background_dark)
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

  # Whether the settings match a preset.
  defp matches_preset?(settings, preset_name) do
    preset = ThemePreview.theme_settings(preset_name)
    ignored = [:scheme, :icon_set, :theme]

    Enum.all?(preset, fn {key, _} ->
      key in ignored or Map.get(settings, key) == Map.get(preset, key)
    end)
  end

  defp custom_theme?(settings), do: not matches_preset?(settings, settings.theme)

  defp color_label(groups, field, value) do
    groups
    |> Enum.find(&(&1.field == field))
    |> Map.fetch!(:options)
    |> Enum.find_value(value, &(&1.value == value && &1.label))
  end

  defp status_swatch_color(value) do
    case value do
      "undefined" -> "var(--fl-color-info)"
      "operational" -> "var(--fl-color-success)"
      "malfunction" -> "var(--fl-color-warning)"
      "critical" -> "var(--fl-color-danger)"
      "destroyed" -> "var(--fl-color-gray-400)"
      _ -> nil
    end
  end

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
    assigns =
      assigns
      |> assign(:active_settings, assigns.preview || assigns.settings)
      |> assign(:button_depth, (assigns.preview || assigns.settings).button_depth == "true")
      |> assign(
        :button_uppercase,
        (assigns.preview || assigns.settings).button_uppercase == "true"
      )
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
            button_uppercase: "phx:button-uppercase",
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
            focus: "phx:focus",
            focus_color: "phx:focus-color",
            motion: "phx:motion",
            surface_light: "phx:surface-light",
            surface_light_strength: "phx:surface-light-strength",
            surface_dark: "phx:surface-dark",
            surface_dark_strength: "phx:surface-dark-strength",
            type_scale: "phx:type-scale",
            font_size: "phx:font-size",
            tracking: "phx:tracking",
            leading: "phx:leading",
            elevation: "phx:elevation",
            palette: "phx:palette",
            background_light: "phx:background-light",
            background_dark: "phx:background-dark",
          }
          const stored = {}
          for (const [field, key] of Object.entries(storageKeys)) {
            const value = localStorage.getItem(key)
            if (value) stored[field] = value
          }
          const urlSettings = JSON.parse(this.el.dataset.themeUrlSettings)
          this.presets = JSON.parse(this.el.dataset.themePresets)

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

              const base = { ...(this.preview || this.committed) }
              const candidate =
                field === "theme"
                  ? {
                      ...(this.presets[value] || base),
                      scheme: base.scheme,
                      icon_set: base.icon_set,
                    }
                  : { ...base, [field]: value }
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

          this.el.addEventListener("fl:drawer:change", () => this.releaseIfIdle(), {
            signal: this.controller.signal,
          })

          // Switches commit directly.
          // synthesized click from double-firing or drifting from the server.
          this.el.addEventListener(
            "click",
            (event) => {
              const toggle = event.target.closest("[data-theme-toggle]")
              if (!toggle || !this.committed) return
              event.preventDefault()
              const field = toggle.dataset.themeToggle
              const on = toggle.dataset.toggleOn
              const value = this.committed[field] === on ? toggle.dataset.toggleOff : on
              this.pushEvent("themes_setting", {
                id: "themes-" + field.replaceAll("_", "-"),
                value,
              })
            },
            { signal: this.controller.signal },
          )

          // Platform-appropriate shortcut labels: the server renders the
          // Apple symbols, and other platforms get Ctrl/Shift instead.
          const apple = /Mac|iPhone|iPad|iPod/.test(navigator.userAgent)
          this.el.querySelectorAll("[data-kbd-modifier]").forEach((kbd) => {
            kbd.textContent = apple ? "⌘" : "Ctrl"
          })
          this.el.querySelectorAll("[data-kbd-shift]").forEach((kbd) => {
            kbd.textContent = apple ? "⇧" : "Shift"
          })

          // Builder shortcuts: D toggles light/dark, R randomizes, 0 resets,
          // and Cmd/Ctrl+Z undoes (Shift redoes). Editable targets keep their
          // native keys, and modified single-key presses stay with the browser.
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

              const mod = event.metaKey || event.ctrlKey
              const key = event.key.toLowerCase()

              if (mod && key === "z") {
                event.preventDefault()
                this.pushEvent(event.shiftKey ? "themes_redo" : "themes_undo", {})
                return
              }

              if (mod || event.altKey || event.shiftKey || event.repeat) return

              if (key === "d") {
                event.preventDefault()
                const current = document.documentElement.getAttribute("data-color-scheme")
                const resolved =
                  current ||
                  (window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light")
                this.pushEvent("themes_setting", {
                  id: "themes-scheme",
                  value: resolved === "dark" ? "light" : "dark",
                })
              } else if (key === "r") {
                event.preventDefault()
                this.pushEvent("themes_randomize", {})
              } else if (key === "0") {
                event.preventDefault()
                this.pushEvent("themes_reset", {})
              }
            },
            { signal: this.controller.signal },
          )

          this.handleEvent("themes_apply", (settings) => {
            const wasRestoring = this.restoring
            this.restoring = false
            this.committed = settings
            this.preview = null
            this.serverPreview = false
            this.releaseIfIdle()
            // Skip the dispatch on restore.
            if (!wasRestoring) {
              window.dispatchEvent(new CustomEvent("phx:set-theme-preview", { detail: settings }))
            }
          })

          this.restoring = true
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
            "button_uppercase",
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
            phx-click={FlintUI.Base.open_modal("themes-code-modal")}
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
            data-theme-presets={JSON.encode!(ThemePreview.theme_presets())}
            class="fl-w-full fl-flex fl-flex-wrap fl-items-center fl-justify-between fl-gap-md fl-border-b fl-border-default fl-bg-surface fl-px-lg fl-py-sm fl-shrink-0"
            style="min-block-size: 3.125rem;"
          >
            <%!-- Left --%>
            <div class="fl-flex fl-flex-wrap fl-items-center fl-gap-sm">
              <.group>
                <.tooltip delay="500">
                  <.button
                    icon={icon_alias(:undo)}
                    aria-label="Undo"
                    square
                    size="sm"
                    depth={@button_depth}
                    phx-click="themes_undo"
                    disabled={@history == []}
                  />
                  <:content>
                    <span class="fl-inline-flex fl-items-center fl-gap-xs">
                      Undo ·
                      <span class="fl-inline-flex fl-gap-xs">
                        <.kbd size="xs" variant="inherit" data-kbd-modifier>⌘</.kbd>
                        <.kbd size="xs" variant="inherit">Z</.kbd>
                      </span>
                    </span>
                  </:content>
                </.tooltip>
                <.tooltip delay="500">
                  <.button
                    icon={icon_alias(:redo)}
                    aria-label="Redo"
                    square
                    size="sm"
                    depth={@button_depth}
                    phx-click="themes_redo"
                    disabled={@future == []}
                  />
                  <:content>
                    <span class="fl-inline-flex fl-items-center fl-gap-xs">
                      Redo ·
                      <span class="fl-inline-flex fl-gap-xs">
                        <.kbd size="xs" variant="inherit" data-kbd-shift>⇧</.kbd>
                        <.kbd size="xs" variant="inherit" data-kbd-modifier>⌘</.kbd>
                        <.kbd size="xs" variant="inherit">Z</.kbd>
                      </span>
                    </span>
                  </:content>
                </.tooltip>
                <.tooltip delay="500">
                  <.button
                    icon={icon_alias(:reload)}
                    aria-label="Reset"
                    square
                    size="sm"
                    depth={@button_depth}
                    phx-click="themes_reset"
                    disabled={@settings == ThemePreview.defaults()}
                  />
                  <:content>
                    <span class="fl-inline-flex fl-items-center fl-gap-xs">
                      Reset ·
                      <.kbd size="xs" variant="inherit">0</.kbd>
                    </span>
                  </:content>
                </.tooltip>
                <.tooltip delay="500">
                  <.button
                    icon={icon_alias(:randomize)}
                    aria-label="Randomize"
                    square
                    size="sm"
                    depth={@button_depth}
                    phx-click="themes_randomize"
                  />
                  <:content>
                    <span class="fl-inline-flex fl-items-center fl-gap-xs">
                      Randomize ·
                      <.kbd size="xs" variant="inherit">R</.kbd>
                    </span>
                  </:content>
                </.tooltip>
              </.group>
            </div>

            <%!-- Right --%>
            <div class="fl-flex fl-flex-wrap fl-items-center fl-gap-sm">
              <%!-- Theme --%>
              <.select
                id="themes-theme"
                name="theme"
                aria-label="Theme"
                data-theme-field="theme"
                class="fl-w-36"
                size="sm"
                value={if custom_theme?(@settings), do: "custom", else: @settings.theme}
                options={@theme_options}
                on_change="themes_setting"
              >
                <:toggle_label :let={option}>
                  <span class="fl-inline-flex fl-items-center fl-gap-sm">
                    <.icon
                      name={
                        if custom_theme?(@settings),
                          do: @theme_icons["custom"],
                          else:
                            Enum.find_value(@theme_options, &(&1.value == option.value && &1.icon))
                      }
                      class="fl-text-muted"
                    />
                    {if custom_theme?(@settings), do: "Custom", else: option.label}
                  </span>
                </:toggle_label>

                <:option :let={option}>
                  <span class="fl-inline-flex fl-items-center fl-gap-sm">
                    <.icon
                      name={Enum.find_value(@theme_options, &(&1.value == option.value && &1.icon))}
                      class="fl-text-muted"
                    />
                    {option.label}
                  </span>
                </:option>
              </.select>

              <%!-- Colors --%>
              <.popover
                id="themes-colors"
                aria_label="Colors"
                style="--fl-popover-max-width: min(16rem, calc(100vw - 1rem));"
              >
                <.button
                  class="fl-w-44 fl-gap-sm"
                  justify="between"
                  aria-label="Colors"
                  size="sm"
                  depth={@button_depth}
                  trigger
                >
                  <span class="fl-inline-flex fl-min-w-0 fl-items-center fl-gap-sm">
                    <span class="fl-inline-flex fl-shrink-0 fl-items-center fl-gap-xs">
                      <.color_swatch
                        color={ThemePreview.swatch(:primary, @settings.primary)}
                        size={8}
                        radius="full"
                        bordered
                      />
                      <.color_swatch
                        color={ThemePreview.swatch(:neutral, @settings.neutral)}
                        size={8}
                        radius="full"
                        bordered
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
                            <.color_swatch
                              color={ThemePreview.swatch(color.field, option.value)}
                              size={8}
                              radius="full"
                              bordered
                            />
                            {option.label}
                          </span>
                        </:toggle_label>

                        <:option :let={option}>
                          <span class="fl-inline-flex fl-items-center fl-gap-sm">
                            <.color_swatch
                              color={ThemePreview.swatch(color.field, option.value)}
                              size={8}
                              radius="full"
                              bordered
                            />
                            {option.label}
                          </span>
                        </:option>
                      </.select>
                    </.setting_row>

                    <.setting_row field="themes-palette" label="Palette">
                      <.select
                        id="themes-palette"
                        name="palette"
                        aria-label="Palette"
                        data-theme-field="palette"
                        size="sm"
                        value={@settings.palette}
                        options={@palette_options}
                        on_change="themes_setting"
                      />
                    </.setting_row>
                  </div>
                </:content>
              </.popover>

              <%!-- Radius --%>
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
                    <div class="fl-flex fl-flex-col fl-gap-sm">
                      <span class="fl-text-xs fl-font-medium fl-text-default">Fonts</span>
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

                    <.separator bleed />

                    <div class="fl-flex fl-flex-col fl-gap-sm">
                      <span class="fl-text-xs fl-font-medium fl-text-default">Treatment</span>
                      <.setting_row field="themes-font-size" label="Size">
                        <.select
                          id="themes-font-size"
                          name="font_size"
                          aria-label="Type size"
                          data-theme-field="font_size"
                          size="sm"
                          value={@settings.font_size}
                          options={@font_size_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>

                      <.setting_row field="themes-tracking" label="Spacing">
                        <.select
                          id="themes-tracking"
                          name="tracking"
                          aria-label="Letter spacing"
                          data-theme-field="tracking"
                          size="sm"
                          value={@settings.tracking}
                          options={@tracking_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>

                      <.setting_row field="themes-leading" label="Leading">
                        <.select
                          id="themes-leading"
                          name="leading"
                          aria-label="Line height"
                          data-theme-field="leading"
                          size="sm"
                          value={@settings.leading}
                          options={@leading_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>

                      <.setting_row
                        field="themes-type-scale"
                        label="Fluid"
                        label_for="themes-type-scale"
                      >
                        <div
                          style="justify-self: end;"
                          data-theme-toggle="type_scale"
                          data-toggle-on="fluid"
                          data-toggle-off="static"
                        >
                          <.switch
                            id="themes-type-scale"
                            size="sm"
                            checked={@settings.type_scale == "fluid"}
                          />
                        </div>
                      </.setting_row>
                    </div>
                  </div>
                </:content>
              </.popover>

              <%!-- Settings --%>
              <.button
                id="themes-settings-trigger"
                size="sm"
                icon={icon_alias(:settings)}
                depth={@button_depth}
                data-drawer-toggle="themes-settings"
              >
                Settings
              </.button>

              <.drawer
                id="themes-settings"
                side="end"
                size="lg"
                modal={false}
                drag="none"
                lock_scroll={false}
                close_label="Close theme settings"
              >
                <:title>Customize Theme</:title>
                <:description>Adjust additional theme settings</:description>

                <.tabs
                  id="themes-settings-tabs"
                  value="global"
                  label="Theme settings sections"
                  variant="segmented"
                  size="sm"
                  scrollable
                >
                  <:tab value="global"><.icon name={icon_alias(:global)} size="sm" />Global</:tab>
                  <:tab value="surfaces">
                    <.icon name={icon_alias(:surfaces)} size="sm" />Surfaces
                  </:tab>
                  <:tab value="components">
                    <.icon name={icon_alias(:components)} size="sm" />Components
                  </:tab>

                  <:panel value="global" class="fl-flex fl-flex-col fl-gap-sm">
                    <div class="fl-flex fl-flex-col fl-gap-sm">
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

                      <.setting_row field="themes-motion" label="Motion">
                        <.select
                          id="themes-motion"
                          name="motion"
                          aria-label="Motion"
                          data-theme-field="motion"
                          size="sm"
                          value={@settings.motion}
                          options={@motion_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>

                      <.setting_row field="themes-elevation" label="Elevation">
                        <.select
                          id="themes-elevation"
                          name="elevation"
                          aria-label="Elevation"
                          data-theme-field="elevation"
                          size="sm"
                          value={@settings.elevation}
                          options={@elevation_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>

                      <.setting_row field="themes-focus" label="Focus style">
                        <.select
                          id="themes-focus"
                          name="focus"
                          aria-label="Focus style"
                          data-theme-field="focus"
                          size="sm"
                          value={@settings.focus}
                          options={@focus_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>

                      <.setting_row field="themes-focus-color" label="Focus color">
                        <.select
                          id="themes-focus-color"
                          name="focus_color"
                          aria-label="Focus color"
                          data-theme-field="focus_color"
                          size="sm"
                          value={@settings.focus_color}
                          options={@focus_color_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                    </div>
                  </:panel>

                  <:panel value="surfaces" class="fl-flex fl-flex-col fl-gap-md">
                    <div class="fl-flex fl-flex-col fl-gap-sm">
                      <span class="fl-text-xs fl-font-medium fl-text-default">Background</span>
                      <.setting_row field="themes-background-light" label="Light">
                        <.select
                          id="themes-background-light"
                          name="background_light"
                          aria-label="Light mode background"
                          data-theme-field="background_light"
                          size="sm"
                          value={@settings.background_light}
                          options={@background_light_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>

                      <.setting_row field="themes-background-dark" label="Dark">
                        <.select
                          id="themes-background-dark"
                          name="background_dark"
                          aria-label="Dark mode background"
                          data-theme-field="background_dark"
                          size="sm"
                          value={@settings.background_dark}
                          options={@background_dark_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                    </div>

                    <.separator bleed />

                    <div class="fl-flex fl-flex-col fl-gap-sm">
                      <span class="fl-text-xs fl-font-medium fl-text-default">Light Surface</span>
                      <.setting_row field="themes-surface-light" label="Color">
                        <.select
                          id="themes-surface-light"
                          name="surface_light"
                          aria-label="Light mode surface tint"
                          data-theme-field="surface_light"
                          size="sm"
                          value={@settings.surface_light}
                          options={@surface_light_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>

                      <.setting_row field="themes-surface-light-strength" label="Strength">
                        <.select
                          id="themes-surface-light-strength"
                          name="surface_light_strength"
                          aria-label="Light mode surface tint strength"
                          data-theme-field="surface_light_strength"
                          size="sm"
                          value={@settings.surface_light_strength}
                          options={@surface_light_strength_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                    </div>

                    <.separator bleed />

                    <div class="fl-flex fl-flex-col fl-gap-sm">
                      <span class="fl-text-xs fl-font-medium fl-text-default">Dark Surface</span>
                      <.setting_row field="themes-surface-dark" label="Color">
                        <.select
                          id="themes-surface-dark"
                          name="surface_dark"
                          aria-label="Dark mode surface tint"
                          data-theme-field="surface_dark"
                          size="sm"
                          value={@settings.surface_dark}
                          options={@surface_dark_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>

                      <.setting_row field="themes-surface-dark-strength" label="Strength">
                        <.select
                          id="themes-surface-dark-strength"
                          name="surface_dark_strength"
                          aria-label="Dark mode surface tint strength"
                          data-theme-field="surface_dark_strength"
                          size="sm"
                          value={@settings.surface_dark_strength}
                          options={@surface_dark_strength_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                    </div>
                  </:panel>

                  <:panel value="components" class="fl-flex fl-flex-col fl-gap-md">
                    <div class="fl-flex fl-flex-col fl-gap-sm">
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
                      <.setting_row field="themes-button-uppercase" label="Uppercase">
                        <.select
                          id="themes-button-uppercase"
                          name="button_uppercase"
                          aria-label="Default button uppercase"
                          data-theme-field="button_uppercase"
                          size="sm"
                          value={@settings.button_uppercase}
                          options={@depth_options}
                          on_change="themes_setting"
                        />
                      </.setting_row>
                    </div>

                    <.separator bleed />

                    <div class="fl-flex fl-flex-col fl-gap-sm">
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

                    <div class="fl-flex fl-flex-col fl-gap-sm">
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
                  </:panel>
                </.tabs>

                <:footer>
                  <.button
                    variant="solid"
                    color="primary"
                    size="sm"
                    depth={@button_depth}
                    phx-click={FlintUI.Base.close_drawer("themes-settings")}
                  >
                    Done
                  </.button>
                </:footer>
              </.drawer>

              <%!-- Color Scheme --%>
              <.tooltip delay="500">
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
                <:content>
                  <span class="fl-inline-flex fl-items-center fl-gap-xs">
                    Color Mode ·
                    <.kbd size="xs" variant="inherit">D</.kbd>
                  </span>
                </:content>
              </.tooltip>
            </div>
          </.group>

          <div
            id="theme-preview-scroller"
            class="fl-flex-1 fl-min-h-0 fl-overflow-x-auto fl-overflow-y-hidden"
          >
            <div
              id="theme-preview-viewport"
              class="fl-overflow-x-hidden fl-overflow-y-auto"
              style="block-size: 100%; scrollbar-width: auto;"
            >
              <div id="kitchen-sink" class="fl-grid fl-p-lg">
                <%!-- Column 1 --%>
                <div class="fl-flex fl-flex-col fl-gap-lg">
                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Savings Targets</:title>
                    <:description>Active milestones for rescue.</:description>

                    <.stack gap="lg">
                      <.stack gap="sm">
                        <.cluster justify="between" align="center" gap="sm">
                          <.text size="xs" color="toned" uppercase>Hatch Fund</.text>
                          <.text size="sm" color="muted">65% achieved</.text>
                        </.cluster>
                        <.number value={4815} format="currency" currency="USD" size="2xl" />
                        <.progress
                          value={65}
                          color="success"
                          size="sm"
                          aria-label="Hatch Fund progress"
                        />
                      </.stack>

                      <.stack gap="sm">
                        <.cluster justify="between" align="center" gap="sm">
                          <.text size="xs" color="toned" uppercase>Rescue Fund</.text>
                          <.text size="sm" color="muted">32% achieved</.text>
                        </.cluster>
                        <.number value={23420} format="currency" currency="USD" size="2xl" />
                        <.progress
                          value={32}
                          color="success"
                          size="sm"
                          aria-label="Rescue Fund progress"
                        />
                      </.stack>
                    </.stack>
                  </.card>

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
                        uppercase={@button_uppercase}
                      >
                        Cancel
                      </.button>
                      <.button
                        variant={@active_settings.button_variant}
                        size={@active_settings.size}
                        depth={@button_depth}
                        uppercase={@button_uppercase}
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
                        class="fl-block fl-w-full fl-aspect-video fl-object-cover dark:fl-hidden"
                        loading="lazy"
                        decoding="async"
                      />
                      <img
                        src="https://images.unsplash.com/photo-1563714272638-882a6309ba7d?auto=format&fit=crop&w=800&q=80"
                        alt="A dark ocean at night"
                        class="fl-hidden fl-w-full fl-aspect-video fl-object-cover dark:fl-block"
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
                      title="Inbox Zero"
                      description="You've done it Champion, you have won at life!"
                      size="sm"
                    >
                      <:media>
                        <.icon
                          name={icon_alias(:reload)}
                          class="fl-animate-spin fl-animate-reverse"
                          color="primary"
                          variant="soft"
                        />
                      </:media>

                      <:actions>
                        <.button
                          variant={@active_settings.button_variant}
                          depth={@button_depth}
                          uppercase={@button_uppercase}
                          size={@active_settings.size}
                          icon={icon_alias(:trophy)}
                        >
                          Get Prize
                        </.button>
                      </:actions>
                    </.empty>
                  </.card>

                  <.card variant={@active_settings.card_variant} depth={@card_depth}>
                    <:title>Frequently Asked Questions</:title>
                    <:description>The Island Edition</:description>

                    <.accordion id="themes-island-faq" variant="separated">
                      <.accordion_item
                        id="themes-faq-island"
                        label="Who built the stations?"
                        class="fl-text-sm"
                        expanded
                      >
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
                    <:header_actions><.close_button /></:header_actions>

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
                        uppercase={@button_uppercase}
                      >
                        Reset
                      </.button>
                      <.button
                        variant={@active_settings.button_variant}
                        depth={@button_depth}
                        uppercase={@button_uppercase}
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

                  <.card variant={@active_settings.card_variant}>
                    <:title>DHARMA Team Enrollment</:title>
                    <:description>Defense Pack Selection</:description>

                    <.radio_group
                      id="plan"
                      name="plan"
                      label="Plan"
                      description="Choose the plan that fits your team."
                      value="pro"
                      variant="card"
                    >
                      <:radio value="free" label="Free" sublabel="$0" />
                      <:radio value="pro" label="Pro" sublabel="$16 per month" />
                      <:radio value="team" label="Team" sublabel="$42 per month" />
                    </.radio_group>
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
                        uppercase={@button_uppercase}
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
                      value="critical"
                      align_item_with_trigger
                      label="Status"
                      hint="Swan"
                      variant={@active_settings.input_variant}
                      size={@active_settings.size}
                    >
                      <:toggle_label :let={option}>
                        <span class="fl-inline-flex fl-items-center fl-gap-sm">
                          <.color_swatch
                            color={status_swatch_color(option.value)}
                            size={8}
                            radius="full"
                            bordered
                          />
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

                      <:panel value="swan" focusable>
                        <p class="fl-text-sm fl-text-muted">
                          The Hatch. Push the button every 108 minutes, or the sky turns purple.
                        </p>
                      </:panel>
                      <:panel value="pearl" focusable>
                        <p class="fl-text-sm fl-text-muted">
                          The observation station. Someone has been watching the watchers.
                        </p>
                      </:panel>
                      <:panel value="orchid" focusable>
                        <p class="fl-text-sm fl-text-muted">
                          The greenhouse. It does not grow plants, it moves time and rabbits.
                        </p>
                      </:panel>
                    </.tabs>
                  </.card>
                </div>
              </div>
            </div>
          </div>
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
          <.button phx-click={FlintUI.Base.close_modal("themes-code-modal")}>Close</.button>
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
