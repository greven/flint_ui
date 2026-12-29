defmodule FlintUIDocsWeb.ShellLiveTest do
  use FlintUIDocsWeb.ConnCase

  import Phoenix.LiveViewTest

  alias FlintUIDocs.ShellPlayground

  # Choice fields render as native radio groups and push through their form, so
  # `_target` arrives as the keyspace list `[field]`. Switches do the same
  # through their own forms. The rest are selects with hook payloads. Region
  # section switches push through the dedicated `shell_section` event.
  @radio_fields ~w(layout sidebar_position header footer)
  @switch_fields ~w(dividers outline sidebar_resizable aside_resizable sidebar_collapsed sticky_header banner)

  defp set_setting(view, id, value) do
    render_hook(view, "shell_setting", setting_params(id, value))
    patch_params(assert_patch(view))
  end

  defp set_section(view, name, enabled) do
    render_hook(view, "shell_section", %{"_target" => [name], name => to_string(enabled)})
    patch_params(assert_patch(view))
  end

  defp setting_params(id, value) do
    field = id |> String.replace_prefix("shell-", "") |> String.replace("-", "_")

    if field in @radio_fields or field in @switch_fields do
      %{"_target" => [field], field => value}
    else
      %{"id" => id, "value" => value}
    end
  end

  defp patch_params(path) do
    case URI.parse(path).query do
      nil -> %{}
      query -> URI.decode_query(query)
    end
  end

  defp share_uri(view) do
    document = view |> render() |> LazyHTML.from_fragment()

    document
    |> LazyHTML.query("#shell-code-url")
    |> LazyHTML.text()
    |> String.trim()
    |> URI.parse()
  end

  defp snippet_text(view) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query("#shell-snippet")
    |> LazyHTML.text()
  end

  test "renders the playground with the default config", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/playground/shell")

    assert html =~ ~s(id="shell-playground")

    # The controls float over the preview instead of disrupting it.
    assert has_element?(view, "#shell-floating-bar")
    assert has_element?(view, ~s(#shell-back-to-docs[href="/"]))
    assert has_element?(view, "#shell-view-code")
    assert has_element?(view, ~s(#shell-settings-trigger[data-drawer-toggle="shell-settings"]))

    assert has_element?(view, "#shell-reset[disabled]")

    # The select at the top of the settings drawer offers Basic and Custom;
    # the default config shows Basic.
    assert has_element?(view, "#shell-preset")
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="basic"]))
    assert has_element?(view, ~s(#shell-preset [data-part="option"][data-value="basic"]))
    assert has_element?(view, ~s(#shell-preset [data-part="option"][data-value="custom"]))

    # The default config: page layout, no rails, fluid measure, header slot.
    assert has_element?(
             view,
             ~s(#playground-shell[data-element="shell"][data-layout="page"][data-collapse="lg"])
           )

    refute has_element?(view, ~s(#playground-shell[data-sidebar]))
    refute has_element?(view, ~s(#playground-shell[data-aside]))
    refute has_element?(view, ~s(#playground-shell[data-container]))
    refute has_element?(view, ~s(#playground-shell[data-inset]))
    assert has_element?(view, ~s(#playground-shell[data-dividers]))
    assert has_element?(view, ~s(#playground-shell[data-outline]))

    assert has_element?(
             view,
             ~s(#playground-shell [data-part="column"] > [data-part="header"])
           )

    refute has_element?(view, ~s(#playground-shell [data-part="banner"]))
    refute has_element?(view, ~s(#playground-shell [data-part="footer"]))
    refute has_element?(view, "#playground-bar")

    assert has_element?(view, ~s(#playground-shell [data-part="main"]))
    assert has_element?(view, ~s(#playground-shell [data-element="page_header"]))
    assert has_element?(view, ~s(#playground-shell [data-element="page_content"]))

    # The controls carry the default config.
    assert has_element?(view, ~s(input[name="layout"][value="page"][checked]))
    assert has_element?(view, ~s(#shell-measure input[type="hidden"][value="fluid"]))
    assert has_element?(view, ~s(#shell-gap input[type="hidden"][value="none"]))
    assert has_element?(view, ~s(#shell-collapse input[type="hidden"][value="lg"]))

    # The region section switches carry the default config: header on,
    # sidebar, aside, and footer off.
    assert has_element?(view, ~s(#shell-section-header[checked]))
    refute has_element?(view, ~s(#shell-section-sidebar[checked]))
    refute has_element?(view, ~s(#shell-section-aside[checked]))
    refute has_element?(view, ~s(#shell-section-footer[checked]))

    # Region controls carry the default config: header layout internal,
    # footer layout internal but disabled with its section off, banner and
    # sticky off.
    assert has_element?(view, ~s(input[name="header"][value="internal"][checked]))

    assert has_element?(
             view,
             ~s(fieldset[disabled] input[name="footer"][value="internal"][checked])
           )

    refute has_element?(view, ~s(#shell-sticky-header[checked]))
    refute has_element?(view, ~s(#shell-banner[checked]))

    # Sections that are off disable their controls: the sidebar selects carry
    # the disabled hook while the header selects stay enabled.
    assert has_element?(view, ~s(#shell-sidebar-size[data-disabled]))
    refute has_element?(view, ~s(#shell-header-surface[data-disabled]))

    # Dividers and outline remain switches: the checkbox carries the on value
    # and a hidden mirror carries the off value, so the form always submits.
    assert has_element?(view, ~s([data-element="switch"] input[name="dividers"][checked]))

    # `content` is set by presets, not directly editable in the drawer, and
    # `rails` is driven by the sidebar/aside section switches covered above.
    for field <- ShellPlayground.fields() -- [:content, :rails] do
      name = Atom.to_string(field)
      id = "shell-#{String.replace(name, "_", "-")}"

      cond do
        name in @radio_fields ->
          assert has_element?(view, "##{id}-0"), "missing control for #{field}"

        name in @switch_fields ->
          assert has_element?(view, "[data-element=\"switch\"] ##{id}[type=\"checkbox\"]"),
                 "missing switch for #{field}"

        true ->
          assert has_element?(view, "##{id}"), "missing control for #{field}"
      end
    end

    assert has_element?(view, ~s(#shell-settings[data-element="drawer"]))
    assert has_element?(view, "#shell-code-modal")
    assert has_element?(view, "#shell-code-url")
    assert has_element?(view, "#shell-snippet")
    assert has_element?(view, "#shell-copy-url")
    assert has_element?(view, "#shell-copy-snippet")
  end

  test "updates the preview shell from the controls", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    payload = set_setting(view, "shell-layout", "app")
    assert payload["layout"] == "app"
    assert has_element?(view, ~s(#playground-shell[data-layout="app"]))

    set_section(view, "section_sidebar", true)
    set_section(view, "section_aside", true)
    assert has_element?(view, ~s(#playground-shell[data-sidebar]))
    assert has_element?(view, ~s(#playground-shell[data-aside]))
    assert has_element?(view, ~s(#playground-shell [data-part="sidebar"]))
    assert has_element?(view, ~s(#playground-shell [data-part="aside"]))

    set_setting(view, "shell-sidebar-position", "end")
    assert has_element?(view, ~s(#playground-shell[data-sidebar-position="end"]))

    set_setting(view, "shell-sidebar-size", "sm")
    assert has_element?(view, ~s(#playground-shell[data-sidebar-size="sm"]))

    # The rail interaction switches render the resize handles and the mini rail.
    set_setting(view, "shell-sidebar-resizable", "true")
    assert has_element?(view, ~s(#playground-shell [data-part="sidebar-resize-handle"]))

    set_setting(view, "shell-aside-resizable", "true")
    assert has_element?(view, ~s(#playground-shell [data-part="aside-resize-handle"]))

    set_setting(view, "shell-sidebar-collapsed", "true")
    assert has_element?(view, ~s(#playground-shell[data-sidebar-collapsed]))

    set_setting(view, "shell-sidebar-collapsed", "false")
    refute has_element?(view, ~s(#playground-shell[data-sidebar-collapsed]))

    set_setting(view, "shell-gap", "lg")
    assert has_element?(view, ~s(#playground-shell[data-gap="lg"]))

    set_setting(view, "shell-sidebar-surface", "soft")
    assert has_element?(view, ~s(#playground-shell[data-sidebar-surface="soft"]))

    set_setting(view, "shell-header-surface", "strong")

    assert has_element?(
             view,
             ~s(#playground-shell [data-part="header"] [data-element="header"][data-surface="strong"])
           )

    set_setting(view, "shell-measure", "bleed")
    assert has_element?(view, ~s(#playground-shell[data-container]))
    assert has_element?(view, ~s(#playground-shell [data-element="header"][data-container]))

    set_setting(view, "shell-measure", "inset-body")
    assert has_element?(view, ~s(#playground-shell[data-inset="body"]))
    refute has_element?(view, ~s(#playground-shell[data-container]))

    set_setting(view, "shell-dividers", "false")
    refute has_element?(view, ~s(#playground-shell[data-dividers]))

    set_setting(view, "shell-collapse", "always")
    assert has_element?(view, ~s(#playground-shell[data-collapse="always"]))

    set_setting(view, "shell-banner", "true")
    assert has_element?(view, ~s(#playground-shell [data-part="banner"]))

    set_setting(view, "shell-footer", "internal")
    assert has_element?(view, ~s(#playground-shell [data-part="footer"]))

    set_setting(view, "shell-footer-surface", "soft")
    assert has_element?(view, ~s(#playground-shell[data-footer-surface="soft"]))

    # The mobile drawer toggle targets the generated sidebar id.
    assert has_element?(
             view,
             ~s([data-drawer-toggle="playground-shell-sidebar"])
           )

    # Invalid values and unknown fields are ignored.
    render_hook(view, "shell_setting", %{"_target" => ["layout"], "layout" => "grid"})
    refute_patched(view)
    assert has_element?(view, ~s(#playground-shell[data-layout="app"]))

    render_hook(view, "shell_setting", %{"id" => "shell-nope", "value" => "app"})
    refute_patched(view)
  end

  test "the region section switches spawn and omit their regions", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    # The rail switches recombine the rails value, keeping the other rail.
    assert set_section(view, "section_sidebar", true) == %{"rails" => "sidebar"}
    assert has_element?(view, ~s(#playground-shell[data-sidebar]))
    refute has_element?(view, ~s(#shell-sidebar-size[data-disabled]))

    assert set_section(view, "section_aside", true) == %{"rails" => "both"}
    assert has_element?(view, ~s(#playground-shell[data-aside]))

    assert set_section(view, "section_sidebar", false) == %{"rails" => "aside"}
    refute has_element?(view, ~s(#playground-shell[data-sidebar]))
    assert has_element?(view, ~s(#playground-shell[data-aside]))
    assert has_element?(view, ~s(#shell-sidebar-size[data-disabled]))
    refute has_element?(view, ~s(#shell-aside-size[data-disabled]))

    assert set_section(view, "section_aside", false) == %{}
    refute has_element?(view, ~s(#playground-shell[data-aside]))

    # The footer switch spawns the footer at the internal layout, and its
    # layout radio picks external without touching the header.
    assert set_section(view, "section_footer", true) == %{"footer" => "internal"}
    assert has_element?(view, ~s(#playground-shell [data-part="footer"]))
    refute has_element?(view, ~s(fieldset[disabled] input[name="footer"]))

    assert set_setting(view, "shell-footer", "external") == %{"footer" => "external"}
    assert has_element?(view, ~s(#playground-shell[data-footer-position="full"]))
    assert has_element?(view, ~s(input[name="header"][value="internal"][checked]))

    assert set_section(view, "section_footer", false) == %{}
    refute has_element?(view, ~s(#playground-shell [data-part="footer"]))

    # The URL restores the section states on a fresh visit.
    {:ok, view, _html} = live(conn, "/playground/shell?rails=both&header=off&footer=external")
    refute has_element?(view, ~s(#shell-section-header[checked]))
    assert has_element?(view, ~s(#shell-section-sidebar[checked]))
    assert has_element?(view, ~s(#shell-section-aside[checked]))
    assert has_element?(view, ~s(#shell-section-footer[checked]))
    assert has_element?(view, ~s(#shell-sticky-header[disabled]))
    refute has_element?(view, ~s(#shell-footer-surface[data-disabled]))
  end

  test "the preview mini rail button syncs the config through the server callback", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell?rails=sidebar")

    assert has_element?(view, "#shell-mini-toggle")
    refute has_element?(view, ~s(#playground-shell[data-sidebar-collapsed]))

    # The Shell hook pushes the toggled state back; the config and URL follow.
    render_hook(view, "shell_mini_toggled", %{"id" => "playground-shell", "collapsed" => true})
    assert patch_params(assert_patch(view))["sidebar_collapsed"] == "true"
    assert has_element?(view, ~s(#playground-shell[data-sidebar-collapsed]))
    assert snippet_text(view) =~ " sidebar_collapsed"

    render_hook(view, "shell_mini_toggled", %{"id" => "playground-shell", "collapsed" => false})
    assert patch_params(assert_patch(view)) == %{"rails" => "sidebar"}
    refute has_element?(view, ~s(#playground-shell[data-sidebar-collapsed]))
  end

  test "a sticky header puts the sticky utilities on the header slot wrapper", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    refute has_element?(view, ~s(#playground-shell [data-part="header"][class~="fl-sticky"]))

    set_setting(view, "shell-sticky-header", "true")

    assert has_element?(
             view,
             ~s(#playground-shell [data-part="header"][class~="fl-sticky"])
           )

    # The header itself stays static inside the shell.
    assert has_element?(
             view,
             ~s|#playground-shell [data-part="header"] [data-element="header"]:not([data-sticky])|
           )
  end

  test "header external renders the bar above the shell and replaces the slot", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    set_setting(view, "shell-header", "external")

    assert has_element?(view, "#playground-bar[data-element='header']")
    refute has_element?(view, ~s(#playground-shell [data-part="column"] > [data-part="header"]))

    # The bar carries the header surface, like the in-column header does.
    set_setting(view, "shell-header-surface", "strong")
    assert has_element?(view, ~s(#playground-bar[data-surface="strong"]))

    # With no rails the bar keeps the content gutter; with rails present it
    # matches their inline padding on both sides.
    refute has_element?(view, ~s(#playground-bar[style*="--fl-header-padding-inline"]))

    set_section(view, "section_sidebar", true)

    assert has_element?(view, ~s(#playground-bar[style*="--fl-header-padding-inline"])),
           "expected the bar to carry the rail inline padding"

    # The footer follows its own setting, never the header's: internal renders
    # in the content column even with the external bar up.
    set_setting(view, "shell-footer", "internal")

    assert has_element?(view, ~s(#playground-shell[data-footer-position="column"]))

    assert has_element?(
             view,
             ~s(#playground-shell [data-part="column"] > [data-part="footer"])
           )

    refute has_element?(view, ~s(#playground-shell[style*="--fl-shell-footer-padding-inline"]))

    # Footer external stays full-width below the body and mimics the bar's padding.
    set_setting(view, "shell-footer", "external")

    assert has_element?(view, ~s(#playground-shell[data-footer-position="full"]))

    assert has_element?(
             view,
             ~s(#playground-shell[data-footer-position="full"][style*="--fl-shell-footer-padding-inline"])
           )

    assert has_element?(view, ~s(#playground-shell > [data-part="footer"]))

    # The bar spans over the rails: it renders before the shell root.
    html = render(view)

    assert :binary.match(html, "playground-bar") |> elem(0) <
             :binary.match(html, "playground-shell") |> elem(0)

    # The banner stays the topmost chrome: hoisted above the bar, out of the shell.
    set_setting(view, "shell-banner", "true")
    refute has_element?(view, ~s(#playground-shell [data-part="banner"]))
    assert has_element?(view, ~s([data-element="alert"]))

    html = render(view)

    assert :binary.match(html, ~s(data-element="alert")) |> elem(0) <
             :binary.match(html, ~s(id="playground-bar")) |> elem(0)

    # Header internal brings the slot back and the banner returns to it; the
    # footer's external setting is untouched by the header change.
    set_setting(view, "shell-header", "internal")
    refute has_element?(view, "#playground-bar")
    assert has_element?(view, ~s(#playground-shell [data-part="banner"]))
    assert has_element?(view, ~s(#playground-shell[data-footer-position="full"]))

    assert has_element?(
             view,
             ~s(#playground-shell [data-part="column"] > [data-part="header"])
           )

    # Header off via its section switch renders neither bar nor slot and
    # disables the section's controls. The banner lives in the Layout
    # section, so it stays enabled and independent of the header.
    set_section(view, "section_header", false)
    refute has_element?(view, ~s(#playground-shell [data-part="column"] > [data-part="header"]))
    refute has_element?(view, "#playground-bar")
    assert has_element?(view, ~s(#shell-sticky-header[disabled]))
    refute has_element?(view, ~s(#shell-banner[disabled]))
    assert has_element?(view, ~s(#shell-header-surface[data-disabled]))
    assert has_element?(view, ~s(fieldset[disabled] input[name="header"]))

    # The switch turns the header back on at the internal layout.
    set_section(view, "section_header", true)
    assert has_element?(view, ~s(#playground-shell [data-part="column"] > [data-part="header"]))
    assert has_element?(view, ~s(input[name="header"][value="internal"][checked]))
    refute has_element?(view, ~s(#shell-sticky-header[disabled]))
  end

  test "the preset select switches between Basic and Custom", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    # Editing a control turns the select to Custom and enables reset.
    set_setting(view, "shell-layout", "app")
    assert has_element?(view, ~s(#playground-shell[data-layout="app"]))
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="custom"]))
    refute has_element?(view, ~s(#shell-reset[disabled]))

    # Selecting Custom itself is a no-op.
    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "custom"})
    refute_patched(view)

    # Selecting Basic restores the defaults and patches a clean URL.
    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "basic"})
    assert assert_patch(view) == "/playground/shell"

    assert has_element?(view, ~s(#playground-shell[data-layout="page"]))
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="basic"]))
    assert has_element?(view, ~s(#shell-reset[disabled]))

    # Selecting Basic again is a no-op.
    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "basic"})
    refute_patched(view)

    # The reset button does the same.
    set_setting(view, "shell-gap", "lg")
    view |> element("#shell-reset") |> render_click()
    assert assert_patch(view) == "/playground/shell"
    assert has_element?(view, ~s(#playground-shell[data-layout="page"]))
    assert has_element?(view, ~s(#shell-reset[disabled]))
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="basic"]))
  end

  test "the theme select re-skins the page without touching the shell config", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    # The select offers the shipped presets, and the default theme renders no attribute.
    assert has_element?(view, ~s(#shell-theme [data-part="option"][data-value="default"]))
    assert has_element?(view, ~s(#shell-theme [data-part="option"][data-value="mono"]))
    refute has_element?(view, ~s(#shell-playground[data-playground-theme]))

    payload = set_setting(view, "shell-theme", "mono")
    assert payload["theme"] == "mono"
    # The hook mirrors this attribute onto <html>, where presets fully apply.
    assert has_element?(view, ~s(#shell-playground[data-playground-theme="mono"]))

    # Component props follow the preset as well: Paper renders soft cards.
    set_setting(view, "shell-theme", "paper")
    assert has_element?(view, ~s(#shell-preview [data-element="card"][data-variant="soft"]))

    # The shell preset stays Basic: the theme only re-skins the preview.
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="basic"]))

    # The generated snippet is unaffected by the preview theme.
    refute snippet_text(view) =~ "mono"

    # The URL restores the theme on a fresh visit.
    {:ok, view, _html} = live(conn, "/playground/shell?theme=mono")
    assert has_element?(view, ~s(#shell-playground[data-playground-theme="mono"]))

    # Reset clears the theme along with the config.
    view |> element("#shell-reset") |> render_click()
    assert assert_patch(view) == "/playground/shell"
    refute has_element?(view, ~s(#shell-playground[data-playground-theme]))
  end

  test "the scheme select forces light or dark across the whole playground", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    assert has_element?(view, ~s(#shell-scheme [data-part="option"][data-value="system"]))
    assert has_element?(view, ~s(#shell-scheme [data-part="option"][data-value="dark"]))
    assert has_element?(view, ~s(#shell-playground[data-color-scheme="system"]))

    payload = set_setting(view, "shell-scheme", "dark")
    assert payload["scheme"] == "dark"
    assert has_element?(view, ~s(#shell-playground[data-color-scheme="dark"]))

    # The shell preset stays Basic and the snippet is unaffected.
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="basic"]))
    refute snippet_text(view) =~ "color-scheme"

    # The URL restores the scheme on a fresh visit.
    {:ok, view, _html} = live(conn, "/playground/shell?scheme=dark")
    assert has_element?(view, ~s(#shell-playground[data-color-scheme="dark"]))

    # Reset restores the system scheme along with the config.
    view |> element("#shell-reset") |> render_click()
    assert assert_patch(view) == "/playground/shell"
    assert has_element?(view, ~s(#shell-playground[data-color-scheme="system"]))
  end

  test "restores the config from URL params", %{conn: conn} do
    {:ok, view, _html} =
      live(conn, "/playground/shell?measure=bleed&rails=sidebar&sticky_header=true")

    assert has_element?(view, ~s(#playground-shell[data-container][data-sidebar]))

    assert has_element?(
             view,
             ~s(#playground-shell [data-part="header"][class~="fl-sticky"])
           )

    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="custom"]))

    {:ok, view, _html} =
      live(conn, "/playground/shell?layout=app&gap=lg&footer=internal&rails=aside")

    assert has_element?(view, ~s(#playground-shell[data-layout="app"][data-gap="lg"][data-aside]))
    assert has_element?(view, ~s(#playground-shell [data-part="footer"]))
    refute has_element?(view, ~s(#playground-shell[data-sidebar]))

    {:ok, view, _html} = live(conn, "/playground/shell?preset=nope&layout=grid")
    assert has_element?(view, ~s(#playground-shell[data-layout="page"]))
    refute has_element?(view, ~s(#playground-shell[data-sidebar]))
  end

  test "patches the URL so the address bar links to the current config", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    render_hook(view, "shell_setting", %{"id" => "shell-layout", "value" => "app"})
    path = assert_patch(view)
    assert patch_params(path) == %{"layout" => "app"}

    # The patched URL restores the config on a fresh visit.
    {:ok, view, _html} = live(conn, path)
    assert has_element?(view, ~s(#playground-shell[data-layout="app"]))
  end

  test "generates a share URL that round-trips the config", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    # The default config is a clean URL.
    uri = share_uri(view)
    assert uri.path == "/playground/shell"
    assert uri.query == nil

    {:ok, view, _html} = live(conn, "/playground/shell")
    assert has_element?(view, ~s(#playground-shell[data-layout="page"]))

    # A customized config encodes only the differing fields and round-trips.
    set_setting(view, "shell-layout", "app")
    set_setting(view, "shell-gap", "lg")
    uri = share_uri(view)
    assert URI.decode_query(uri.query) == %{"layout" => "app", "gap" => "lg"}

    {:ok, view, _html} = live(conn, "/playground/shell?" <> uri.query)
    assert has_element?(view, ~s(#playground-shell[data-layout="app"][data-gap="lg"]))
  end

  test "renders the HEEx snippet for the current config", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    snippet = snippet_text(view)
    assert snippet =~ ~s(<.shell id="app-shell" surface="transparent">)
    assert snippet =~ "<.page_header"
    refute snippet =~ ~s(data-drawer-toggle)

    set_setting(view, "shell-layout", "app")
    set_section(view, "section_sidebar", true)
    set_setting(view, "shell-sidebar-position", "end")

    snippet = snippet_text(view)
    assert snippet =~ ~s(layout="app")
    assert snippet =~ ~s(sidebar_position="end")
    assert snippet =~ ~s(data-drawer-toggle="app-shell-sidebar")
    assert snippet =~ "<:sidebar>"

    set_setting(view, "shell-header", "external")
    snippet = snippet_text(view)
    assert snippet =~ ~s(<.header id="app-bar")
    refute snippet =~ "<:header>"
  end
end
