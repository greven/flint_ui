defmodule FlintUIDocsWeb.ThemesLiveTest do
  use FlintUIDocsWeb.ConnCase

  import Phoenix.LiveViewTest

  @defaults %{
    scheme: "system",
    theme: "default",
    icon_set: "lucide",
    radius: "0.25rem",
    size: "md",
    button_variant: "surface",
    button_depth: "true",
    button_uppercase: "false",
    card_variant: "solid",
    card_depth: "true",
    input_variant: "surface",
    primary: "blue",
    neutral: "neutral",
    success: "green",
    info: "blue",
    warning: "yellow",
    danger: "red",
    body_font: "system",
    heading_font: "system",
    code_font: "system-mono",
    focus: "ring",
    focus_color: "blue",
    motion: "full",
    surface_light: "neutral",
    surface_light_strength: "standard",
    surface_dark: "neutral",
    surface_dark_strength: "standard",
    type_scale: "static",
    font_size: "standard",
    tracking: "standard",
    leading: "standard",
    elevation: "standard",
    palette: "tailwind",
    background_light: "standard",
    background_dark: "standard"
  }

  defp assert_applied(view, expected) do
    assert_push_event(view, "themes_apply", payload)
    assert payload == expected
  end

  defp set_setting(view, expected, id, field, value) do
    view |> render_hook("themes_setting", %{"id" => id, "value" => value})
    updated = apply_setting(expected, field, value)
    assert_applied(view, updated)
    assert has_element?(view, ~s(##{id} input[type="hidden"][value="#{value}"]))
    updated
  end

  # Selecting a preset applies its complete settings, resetting other fields.
  # Scheme and icon set are user preferences that persist across presets.
  defp apply_setting(expected, :theme, value) do
    value
    |> FlintUIDocs.ThemePreview.theme_settings()
    |> Map.put(:scheme, expected.scheme)
    |> Map.put(:icon_set, expected.icon_set)
  end

  defp apply_setting(expected, field, value), do: Map.put(expected, field, value)

  defp share_uri(view) do
    document = view |> render() |> LazyHTML.from_fragment()

    document
    |> LazyHTML.query("#themes-code-url")
    |> LazyHTML.text()
    |> String.trim()
    |> URI.parse()
  end

  defp trigger_text(view, id) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(~s(##{id} > [data-element="button"] > span))
    |> LazyHTML.text()
    |> String.trim()
  end

  test "renders the theme controls with the shipped presets", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/docs/themes")

    assert html =~ ~s(id="theme-preview")
    assert has_element?(view, "#theme-preview-bar")
    assert has_element?(view, ~s([data-header] [data-part="actions"] #themes-get-code))
    assert has_element?(view, "#themes-code-modal")
    assert has_element?(view, "#themes-code-url")

    assert has_element?(
             view,
             ~s(#themes-colors > [data-element="button"] > [data-part="indicator"][aria-hidden="true"][data-default])
           )

    for {id, value} <- [
          {"themes-scheme", "system"},
          {"themes-theme", "default"},
          {"themes-radius", "0.25rem"},
          {"themes-size", "md"},
          {"themes-button-variant", "surface"},
          {"themes-button-depth", "true"},
          {"themes-button-uppercase", "false"},
          {"themes-card-variant", "solid"},
          {"themes-card-depth", "true"},
          {"themes-input-variant", "surface"},
          {"themes-primary", "blue"},
          {"themes-neutral", "neutral"},
          {"themes-success", "green"},
          {"themes-info", "blue"},
          {"themes-warning", "yellow"},
          {"themes-danger", "red"},
          {"themes-icon-set", "lucide"},
          {"themes-body-font", "system"},
          {"themes-heading-font", "system"},
          {"themes-code-font", "system-mono"},
          {"themes-focus", "ring"},
          {"themes-focus-color", "blue"},
          {"themes-motion", "full"},
          {"themes-surface-light", "neutral"},
          {"themes-surface-light-strength", "standard"},
          {"themes-surface-dark", "neutral"},
          {"themes-surface-dark-strength", "standard"},
          {"themes-font-size", "standard"},
          {"themes-tracking", "standard"},
          {"themes-leading", "standard"},
          {"themes-elevation", "standard"},
          {"themes-palette", "tailwind"},
          {"themes-background-light", "standard"},
          {"themes-background-dark", "standard"}
        ] do
      assert has_element?(view, ~s(##{id} input[type="hidden"][value="#{value}"]))
    end

    for id <-
          ~w(themes-primary themes-neutral themes-success themes-info themes-warning themes-danger) do
      assert has_element?(view, ~s(#themes-colors-content ##{id}))
    end

    assert has_element?(view, ~s(#themes-theme [data-part="option"][data-value="modern"]))
    assert has_element?(view, ~s(#themes-theme [data-part="option"][data-value="mono"]))
    refute has_element?(view, ~s(#themes-theme [data-part="option"][data-value="pastel"]))

    assert has_element?(
             view,
             ~s(#themes-scheme [data-part="item"][data-value="system"][aria-checked="true"])
           )

    assert has_element?(
             view,
             ~s(#themes-scheme [data-part="item"][data-value="light"][aria-checked="false"])
           )

    assert has_element?(view, ~s(#themes-scheme[data-surface="transparent"]))

    for {value, icon} <- [
          {"light", "fl-icon-light"},
          {"dark", "fl-icon-dark"},
          {"system", "fl-icon-system"}
        ] do
      assert has_element?(
               view,
               ~s(#themes-scheme [data-part="item"][data-value="#{value}"] [data-element="icon"][class~="#{icon}"])
             )
    end

    assert has_element?(view, "#theme-preview-bar[data-theme-settings]")
    assert has_element?(view, "#theme-preview-bar[data-theme-presets]")

    for {id, field} <- [
          {"themes-theme", "theme"},
          {"themes-radius", "radius"},
          {"themes-icon-set", "icon_set"},
          {"themes-size", "size"},
          {"themes-button-variant", "button_variant"},
          {"themes-button-depth", "button_depth"},
          {"themes-button-uppercase", "button_uppercase"},
          {"themes-card-variant", "card_variant"},
          {"themes-card-depth", "card_depth"},
          {"themes-input-variant", "input_variant"},
          {"themes-primary", "primary"},
          {"themes-neutral", "neutral"},
          {"themes-success", "success"},
          {"themes-info", "info"},
          {"themes-warning", "warning"},
          {"themes-danger", "danger"},
          {"themes-body-font", "body_font"},
          {"themes-heading-font", "heading_font"},
          {"themes-code-font", "code_font"},
          {"themes-focus", "focus"},
          {"themes-focus-color", "focus_color"},
          {"themes-motion", "motion"},
          {"themes-surface-light", "surface_light"},
          {"themes-surface-light-strength", "surface_light_strength"},
          {"themes-surface-dark", "surface_dark"},
          {"themes-surface-dark-strength", "surface_dark_strength"},
          {"themes-font-size", "font_size"},
          {"themes-tracking", "tracking"},
          {"themes-leading", "leading"},
          {"themes-elevation", "elevation"},
          {"themes-palette", "palette"},
          {"themes-background-light", "background_light"},
          {"themes-background-dark", "background_dark"}
        ] do
      assert has_element?(view, ~s(##{id}[data-theme-field="#{field}"]))
    end

    for id <-
          ~w(themes-size themes-motion themes-elevation themes-focus themes-focus-color
             themes-background-light themes-background-dark themes-surface-light
             themes-surface-light-strength themes-surface-dark themes-surface-dark-strength
             themes-button-variant themes-button-depth themes-button-uppercase
             themes-card-variant themes-card-depth themes-input-variant) do
      assert has_element?(view, ~s(#themes-settings ##{id}))
    end

    assert has_element?(view, ~s([data-element="icon"][class~="fl-icon-key"]))

    for {id, options} <- [
          {"themes-size", ~w(xs sm md lg xl)},
          {"themes-button-variant", ~w(solid soft subtle surface outline ghost link)},
          {"themes-button-depth", ~w(true false)},
          {"themes-button-uppercase", ~w(true false)},
          {"themes-card-variant", ~w(solid soft strong ghost)},
          {"themes-card-depth", ~w(true false)},
          {"themes-input-variant", ~w(surface filled outlined)}
        ] do
      for option <- options do
        assert has_element?(view, ~s(##{id} [data-part="option"][data-value="#{option}"]))
      end
    end

    for id <-
          ~w(themes-theme themes-radius themes-icon-set themes-size themes-button-variant
             themes-button-depth themes-card-variant themes-card-depth themes-input-variant
             themes-primary themes-neutral themes-success themes-info themes-warning
             themes-danger themes-body-font themes-heading-font themes-code-font themes-focus
             themes-focus-color themes-motion themes-surface-light themes-surface-light-strength
             themes-surface-dark themes-surface-dark-strength
             themes-font-size themes-tracking
             themes-leading themes-elevation themes-button-uppercase
             themes-palette themes-background-light themes-background-dark) do
      assert has_element?(view, ~s(##{id}[data-size="sm"]))
    end

    for id <-
          ~w(themes-size themes-button-variant themes-button-depth themes-button-uppercase
             themes-card-variant themes-card-depth themes-input-variant
             themes-surface-light themes-surface-light-strength themes-surface-dark
             themes-surface-dark-strength) do
      assert has_element?(view, ~s(##{id}-combobox))
      assert has_element?(view, ~s(#themes-settings label[for="#{id}-combobox"]))
    end

    for color <- ~w(primary neutral success info warning danger) do
      assert has_element?(view, ~s(#themes-colors label[for="themes-#{color}-combobox"]))
    end

    # The drawer divides settings into three tabs. Surfaces has two bleed
    # separators (Background | Light Surface | Dark Surface) and Components
    # has two; Global needs none.
    for {panel, expected} <- [{"global", 0}, {"surfaces", 2}, {"components", 2}] do
      separators =
        view
        |> render()
        |> LazyHTML.from_fragment()
        |> LazyHTML.query(
          ~s(#themes-settings-tabs [data-part="panel"][data-value="#{panel}"] [data-element="separator"][data-bleed])
        )
        |> Enum.count()

      assert separators == expected
    end

    assert has_element?(
             view,
             ~s(#themes-settings[data-element="drawer"][data-side="end"][data-size="lg"])
           )

    refute has_element?(view, ~s(#themes-settings[data-modal]))

    assert has_element?(
             view,
             ~s(#themes-settings-trigger[data-drawer-toggle="themes-settings"])
           )

    assert has_element?(view, ~s(#themes-settings-tabs[data-element="tabs"][data-scrollable]))

    for {value, label} <- [
          {"global", "Global"},
          {"surfaces", "Surfaces"},
          {"components", "Components"}
        ] do
      assert has_element?(
               view,
               ~s(#themes-settings-tabs [data-part="tab"][data-value="#{value}"]),
               label
             )

      assert has_element?(
               view,
               ~s(#themes-settings-tabs [data-part="panel"][data-value="#{value}"])
             )
    end

    assert has_element?(view, ~s(#themes-settings span), "Background")
    assert has_element?(view, ~s(#themes-settings span), "Surface")
    assert has_element?(view, ~s(#themes-scheme[data-size="sm"]))

    assert has_element?(
             view,
             ~s(#themes-settings [data-part="footer"] [data-element="button"]),
             "Done"
           )

    assert has_element?(
             view,
             ~s(#theme-preview-bar [data-element="button"][aria-label="Undo"][data-size="sm"])
           )
  end

  test "toolbar tooltips hint the builder keyboard shortcuts", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    # Undo and redo carry the platform modifier key, redo also the shift
    # key, and randomize and reset their single keys. The hook swaps the
    # Apple symbols for Ctrl/Shift on other platforms.
    assert has_element?(view, ~s(#theme-preview-bar [data-kbd-modifier]))
    assert has_element?(view, ~s(#theme-preview-bar [data-kbd-shift]))
    assert has_element?(view, ~s(#theme-preview-bar [data-kbd]), "R")
    assert has_element?(view, ~s(#theme-preview-bar [data-kbd]), "0")
  end

  test "renders and updates typography fonts", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    assert has_element?(
             view,
             ~s(#themes-typography > [data-element="button"] [data-element="icon"][class~="fl-icon-typography"])
           )

    assert trigger_text(view, "themes-typography") == "System"

    assert has_element?(
             view,
             ~s(#themes-typography > [data-element="button"][aria-label="Typography, System"])
           )

    for {id, _label, field, value} <- [
          {"themes-body-font", "Body", "body_font", "system"},
          {"themes-heading-font", "Headings", "heading_font", "system"},
          {"themes-code-font", "Code", "code_font", "system-mono"}
        ] do
      assert has_element?(view, ~s(#themes-typography label[for="#{id}-combobox"]))
      assert has_element?(view, ~s(##{id}[data-theme-field="#{field}"][data-size="sm"]))
      assert has_element?(view, ~s(##{id} input[type="hidden"][value="#{value}"]))
    end

    assert has_element?(
             view,
             ~s(#themes-body-font [data-part="option"][data-value="bricolage-grotesque"])
           )

    assert has_element?(
             view,
             ~s(#themes-heading-font [data-part="option"][data-value="fraunces"])
           )

    assert has_element?(
             view,
             ~s(#themes-code-font [data-part="option"][data-value="jetbrains-mono"])
           )

    refute has_element?(view, ~s(#themes-body-font [data-part="option"][data-value="fira-code"]))

    expected = set_setting(view, @defaults, "themes-body-font", :body_font, "inter")
    expected = set_setting(view, expected, "themes-heading-font", :heading_font, "fraunces")
    expected = set_setting(view, expected, "themes-code-font", :code_font, "jetbrains-mono")
    assert trigger_text(view, "themes-typography") == "Inter"

    view |> render_hook("themes_setting", %{"id" => "themes-body-font", "value" => "comic-sans"})
    refute_push_event(view, "themes_apply", _)
    assert has_element?(view, ~s(#themes-body-font input[type="hidden"][value="inter"]))

    set_setting(view, expected, "themes-body-font", :body_font, "bricolage-grotesque")
    assert trigger_text(view, "themes-typography") == "Bricolage Grotesque"

    assert has_element?(
             view,
             ~s(#themes-typography > [data-element="button"][aria-label="Typography, Bricolage Grotesque"])
           )
  end

  test "renders the treatment section and toggles the fluid switch", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    # Two sections — Fonts and Treatment — divided by one bleed separator.
    assert has_element?(view, ~s(#themes-typography-content span), "Fonts")
    assert has_element?(view, ~s(#themes-typography-content span), "Treatment")

    separators =
      view
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query(~s(#themes-typography-content [data-element="separator"][data-bleed]))
      |> Enum.count()

    assert separators == 1

    for {id, field, options} <- [
          {"themes-font-size", "font_size", ~w(standard compact large)},
          {"themes-tracking", "tracking", ~w(standard tight wide)},
          {"themes-leading", "leading", ~w(standard tight relaxed)}
        ] do
      assert has_element?(view, ~s(#themes-typography label[for="#{id}-combobox"]))
      assert has_element?(view, ~s(##{id}[data-theme-field="#{field}"][data-size="sm"]))
      assert has_element?(view, ~s(##{id} input[type="hidden"][value="standard"]))

      for option <- options do
        assert has_element?(view, ~s(##{id} [data-part="option"][data-value="#{option}"]))
      end
    end

    # The Fluid switch replaces the old Scale select: off (static) by default.
    assert has_element?(view, ~s(#themes-typography label[for="themes-type-scale"]))

    assert has_element?(
             view,
             ~s(#themes-typography-content [data-element="switch"][data-size="sm"] #themes-type-scale[role="switch"])
           )

    refute has_element?(view, ~s(#themes-type-scale[checked]))

    view |> render_hook("themes_setting", %{"id" => "themes-type-scale", "value" => "fluid"})
    assert_applied(view, %{@defaults | type_scale: "fluid"})
    assert has_element?(view, ~s(#themes-type-scale[checked]))

    view |> render_hook("themes_setting", %{"id" => "themes-type-scale", "value" => "static"})
    assert_applied(view, @defaults)
    refute has_element?(view, ~s(#themes-type-scale[checked]))
  end

  test "selecting a theme applies its settings but preserves scheme and icon set", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    # Set a non-default scheme and icon set first — these must survive theme switches.
    expected = set_setting(view, @defaults, "themes-scheme", :scheme, "dark")
    expected = set_setting(view, expected, "themes-icon-set", :icon_set, "heroicons")

    # Tweak fields first so the reset is observable.
    expected = set_setting(view, expected, "themes-radius", :radius, "0.5rem")
    expected = set_setting(view, expected, "themes-primary", :primary, "violet")

    expected = set_setting(view, expected, "themes-theme", :theme, "mono")
    assert expected.radius == "0.75rem"
    assert expected.primary == "neutral"
    assert expected.body_font == "geist"
    assert expected.button_variant == "solid"
    # Scheme and icon set are preserved, not reset by the preset.
    assert expected.scheme == "dark"
    assert expected.icon_set == "heroicons"
    assert has_element?(view, ~s(#themes-radius input[type="hidden"][value="0.75rem"]))
    assert has_element?(view, ~s(#themes-primary input[type="hidden"][value="neutral"]))
    assert has_element?(view, ~s(#themes-scheme input[type="hidden"][value="dark"]))
    assert trigger_text(view, "themes-typography") == "Geist"

    expected = set_setting(view, expected, "themes-theme", :theme, "modern")
    assert expected.primary == "amber"
    assert expected.radius == "0rem"
    assert expected.body_font == "space-grotesk"
    assert expected.scheme == "dark"
    assert expected.icon_set == "heroicons"

    expected = set_setting(view, expected, "themes-theme", :theme, "default")
    assert expected.scheme == "dark"
    assert expected.icon_set == "heroicons"
    assert expected.radius == @defaults.radius
    assert expected.primary == @defaults.primary
  end

  test "clicking the active preset resets customized settings", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    expected = set_setting(view, @defaults, "themes-theme", :theme, "mono")
    mono_radius = expected.radius

    # Customize a field — settings deviate from the mono preset.
    expected = set_setting(view, expected, "themes-radius", :radius, "0.125rem")
    assert has_element?(view, ~s(#themes-theme input[type="hidden"][value="custom"]))

    # Clicking "mono" again resets every field to the preset's values,
    # even though settings.theme was already "mono".
    expected = set_setting(view, expected, "themes-theme", :theme, "mono")
    assert expected.radius == mono_radius
    assert has_element?(view, ~s(#themes-theme input[type="hidden"][value="mono"]))
  end

  test "theme dropdown lists every shipped preset", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/docs/themes")

    theme_text =
      html
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("#themes-theme")
      |> LazyHTML.text()

    for preset <- FlintUI.Theme.presets() do
      label = preset |> Atom.to_string() |> String.capitalize()
      assert theme_text =~ label, "expected #{label} in the theme dropdown"
    end
  end

  test "palette dropdown lists every shipped palette", %{conn: conn} do
    {:ok, _view, html} = live(conn, ~p"/docs/themes")

    palette_text =
      html
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("#themes-palette")
      |> LazyHTML.text()

    for value <- FlintUI.Preset.values(:palette) do
      label = String.capitalize(value)
      assert palette_text =~ label, "expected #{label} in the palette dropdown"
    end
  end

  test "generates a share URL with a short preset code", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    default_preset = FlintUI.Preset.encode(@defaults)

    assert view |> share_uri() |> Map.fetch!(:query) |> URI.decode_query() == %{
             "preset" => default_preset
           }

    expected = set_setting(view, @defaults, "themes-theme", :theme, "mono")
    expected = set_setting(view, expected, "themes-scheme", :scheme, "dark")
    expected = set_setting(view, expected, "themes-size", :size, "lg")
    expected = set_setting(view, expected, "themes-heading-font", :heading_font, "fraunces")

    uri = share_uri(view)
    preset = uri.query |> URI.decode_query() |> Map.fetch!("preset")

    assert uri.scheme in ["http", "https"]
    assert uri.path == "/docs/themes"
    assert preset == FlintUI.Preset.encode(expected)
    assert String.length(preset) <= 15
  end

  test "restores settings from a preset URL", %{conn: conn} do
    settings = %{
      @defaults
      | theme: "mono",
        scheme: "dark",
        size: "lg",
        primary: "violet",
        body_font: "inter",
        heading_font: "fraunces",
        code_font: "jetbrains-mono"
    }

    {:ok, view, _html} =
      live(conn, "/docs/themes?preset=" <> FlintUI.Preset.encode(settings))

    assert has_element?(view, ~s(#themes-theme input[type="hidden"][value="custom"]))
    assert has_element?(view, ~s(#themes-scheme input[type="hidden"][value="dark"]))
    assert has_element?(view, ~s(#themes-size input[type="hidden"][value="lg"]))
    assert has_element?(view, ~s(#themes-primary input[type="hidden"][value="violet"]))
    assert has_element?(view, ~s(#themes-body-font input[type="hidden"][value="inter"]))
    assert has_element?(view, ~s(#themes-heading-font input[type="hidden"][value="fraunces"]))
    assert has_element?(view, ~s(#themes-code-font input[type="hidden"][value="jetbrains-mono"]))

    assert has_element?(
             view,
             ~s|#kitchen-sink [data-element="button"][data-size="lg"]|
           )
  end

  test "ignores an invalid preset", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/themes?preset=not-a-preset")

    assert has_element?(view, ~s(#themes-theme input[type="hidden"][value="default"]))
    assert has_element?(view, ~s(#themes-size input[type="hidden"][value="md"]))
  end

  test "refresh restores the selected preset from sparse stored settings", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    # The client persists only fields that deviate from the active preset;
    # the rest round-trip through the preset itself on restore.
    render_hook(view, "themes_restore", %{
      "theme" => "mocha",
      "palette" => "catppuccin",
      "button_variant" => "solid",
      "input_variant" => "filled"
    })

    assert has_element?(view, ~s(#themes-theme input[type="hidden"][value="mocha"]))
    assert has_element?(view, ~s(#themes-palette input[type="hidden"][value="catppuccin"]))
    assert has_element?(view, ~s(#themes-primary input[type="hidden"][value="purple"]))
    assert has_element?(view, ~s(#themes-radius input[type="hidden"][value="0.75rem"]))

    render_hook(view, "themes_restore", %{"theme" => "mono", "button_variant" => "solid"})

    assert has_element?(view, ~s(#themes-theme input[type="hidden"][value="mono"]))
    assert has_element?(view, ~s(#themes-radius input[type="hidden"][value="0.75rem"]))
    assert has_element?(view, ~s(#themes-primary input[type="hidden"][value="neutral"]))
  end

  test "refresh keeps locally customized fields as custom", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    render_hook(view, "themes_restore", %{
      "theme" => "mono",
      "button_variant" => "solid",
      "radius" => "0.125rem"
    })

    assert has_element?(view, ~s(#themes-theme input[type="hidden"][value="custom"]))
    assert has_element?(view, ~s(#themes-radius input[type="hidden"][value="0.125rem"]))
  end

  test "updates each setting from its picker", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    expected = @defaults
    expected = set_setting(view, expected, "themes-theme", :theme, "mono")
    expected = set_setting(view, expected, "themes-scheme", :scheme, "dark")
    expected = set_setting(view, expected, "themes-radius", :radius, "0.5rem")
    expected = set_setting(view, expected, "themes-size", :size, "lg")
    expected = set_setting(view, expected, "themes-button-variant", :button_variant, "ghost")
    expected = set_setting(view, expected, "themes-button-depth", :button_depth, "false")
    expected = set_setting(view, expected, "themes-card-variant", :card_variant, "soft")
    expected = set_setting(view, expected, "themes-card-depth", :card_depth, "false")
    expected = set_setting(view, expected, "themes-input-variant", :input_variant, "outlined")
    expected = set_setting(view, expected, "themes-primary", :primary, "violet")
    expected = set_setting(view, expected, "themes-neutral", :neutral, "zinc")
    expected = set_setting(view, expected, "themes-success", :success, "emerald")
    expected = set_setting(view, expected, "themes-info", :info, "cyan")
    expected = set_setting(view, expected, "themes-warning", :warning, "amber")
    expected = set_setting(view, expected, "themes-danger", :danger, "rose")
    expected = set_setting(view, expected, "themes-body-font", :body_font, "inter")
    expected = set_setting(view, expected, "themes-heading-font", :heading_font, "fraunces")
    expected = set_setting(view, expected, "themes-code-font", :code_font, "jetbrains-mono")
    set_setting(view, expected, "themes-icon-set", :icon_set, "heroicons")

    view |> render_hook("themes_setting", %{"id" => "themes-primary", "value" => "not-a-hue"})
    refute_push_event(view, "themes_apply", _)
    assert has_element?(view, ~s(#themes-primary input[type="hidden"][value="violet"]))
  end

  test "applies component defaults to the preview", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    expected = @defaults
    expected = set_setting(view, expected, "themes-size", :size, "lg")
    expected = set_setting(view, expected, "themes-button-variant", :button_variant, "ghost")
    expected = set_setting(view, expected, "themes-button-depth", :button_depth, "false")
    expected = set_setting(view, expected, "themes-button-uppercase", :button_uppercase, "true")
    expected = set_setting(view, expected, "themes-card-variant", :card_variant, "soft")
    expected = set_setting(view, expected, "themes-card-depth", :card_depth, "false")
    set_setting(view, expected, "themes-input-variant", :input_variant, "outlined")

    assert has_element?(
             view,
             ~s|#kitchen-sink [data-element="button"][data-size="lg"][data-variant="ghost"]:not([data-depth])|
           )

    assert has_element?(view, ~s|#kitchen-sink [data-element="button"][data-uppercase]|)

    assert has_element?(
             view,
             ~s|#kitchen-sink [data-element="card"][data-variant="soft"]:not([data-depth])|
           )

    assert has_element?(
             view,
             ~s(#kitchen-sink [data-element="input"][data-size="lg"][data-variant="outlined"])
           )
  end

  test "previews component defaults without committing them", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    stringify = fn settings ->
      Map.new(settings, fn {field, value} -> {Atom.to_string(field), value} end)
    end

    preview =
      @defaults
      |> Map.merge(%{
        size: "lg",
        button_variant: "ghost",
        button_depth: "false",
        card_variant: "soft",
        card_depth: "false",
        input_variant: "outlined"
      })
      |> stringify.()

    view |> render_hook("themes_preview", preview)

    assert has_element?(
             view,
             ~s|#kitchen-sink [data-element="button"][data-size="lg"][data-variant="ghost"]:not([data-depth])|
           )

    assert has_element?(
             view,
             ~s|#kitchen-sink [data-element="card"][data-variant="soft"]:not([data-depth])|
           )

    assert has_element?(view, ~s(#themes-size input[type="hidden"][value="md"]))
    refute_push_event(view, "themes_apply", _)

    view |> render_hook("themes_preview", stringify.(@defaults))

    assert has_element?(
             view,
             ~s(#kitchen-sink [data-element="button"][data-size="md"][data-variant="surface"][data-depth])
           )

    assert has_element?(
             view,
             ~s(#kitchen-sink [data-element="card"][data-variant="solid"][data-depth])
           )
  end

  test "restores, undoes, redoes, resets, and randomizes settings", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/docs/themes")

    # Mirrors the localStorage state a real browser produces: theme-init.js
    # persists every field on commit, including the server-rendered ones
    # (size, button_variant, ...), which the ThemesPreview hook reads back on
    # mount and pushes as themes_restore. Keep these keys in sync with the
    # serverFields list in assets/js/theme-init.js.
    stored = %{
      "scheme" => "dark",
      "theme" => "mono",
      "icon_set" => "phosphor",
      "radius" => "0.5rem",
      "size" => "lg",
      "button_variant" => "solid",
      "button_depth" => "false",
      "card_variant" => "soft",
      "card_depth" => "false",
      "input_variant" => "filled",
      "primary" => "violet",
      "neutral" => "zinc",
      "success" => "emerald",
      "info" => "cyan",
      "warning" => "amber",
      "danger" => "rose",
      "body_font" => "inter",
      "heading_font" => "fraunces",
      "code_font" => "jetbrains-mono"
    }

    restored = %{
      @defaults
      | theme: "mono",
        scheme: "dark",
        icon_set: "phosphor",
        radius: "0.5rem",
        size: "lg",
        button_variant: "solid",
        button_depth: "false",
        card_variant: "soft",
        card_depth: "false",
        input_variant: "filled",
        primary: "violet",
        neutral: "zinc",
        success: "emerald",
        info: "cyan",
        warning: "amber",
        danger: "rose",
        body_font: "inter",
        heading_font: "fraunces",
        code_font: "jetbrains-mono",
        # Fields the client did not store fall back to the mono preset.
        focus_color: "primary"
    }

    view |> render_hook("themes_restore", stored)
    assert_applied(view, restored)
    assert has_element?(view, ~s(#themes-theme input[type="hidden"][value="custom"]))
    assert has_element?(view, ~s(#themes-scheme input[type="hidden"][value="dark"]))
    assert has_element?(view, ~s(#themes-neutral input[type="hidden"][value="zinc"]))
    assert has_element?(view, ~s(#themes-heading-font input[type="hidden"][value="fraunces"]))

    view |> render_click("themes_reset")
    assert_applied(view, @defaults)
    assert has_element?(view, ~s(#themes-theme input[type="hidden"][value="default"]))

    view |> render_click("themes_undo")
    assert_applied(view, restored)

    view |> render_click("themes_redo")
    assert_applied(view, @defaults)

    current = set_setting(view, @defaults, "themes-theme", :theme, "mono")

    view |> render_click("themes_randomize")
    assert_push_event(view, "themes_apply", randomized)
    assert Map.keys(randomized) |> Enum.sort() == Map.keys(@defaults) |> Enum.sort()
    assert randomized.theme == "mono"

    for field <- [
          :icon_set,
          :radius,
          :size,
          :button_variant,
          :button_uppercase,
          :card_variant,
          :input_variant,
          :primary,
          :neutral,
          :body_font,
          :heading_font,
          :code_font,
          :motion,
          :surface_light,
          :surface_light_strength,
          :surface_dark,
          :surface_dark_strength,
          :type_scale,
          :font_size,
          :tracking,
          :leading,
          :elevation,
          :palette,
          :background_light,
          :background_dark
        ] do
      assert randomized[field] != current[field]
    end

    for field <- [:scheme, :theme, :success, :info, :warning, :danger, :focus, :focus_color] do
      assert randomized[field] == current[field]
    end

    view |> render_click("themes_undo")
    assert_applied(view, current)
  end
end
