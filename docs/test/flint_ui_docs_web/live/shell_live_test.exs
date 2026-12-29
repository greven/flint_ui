defmodule FlintUIDocsWeb.ShellLiveTest do
  use FlintUIDocsWeb.ConnCase

  import Phoenix.LiveViewTest

  alias FlintUIDocs.ShellPlayground

  # Choice fields render as native radio groups and push through their form, so
  # `_target` arrives as the keyspace list `[field]`. Switches do the same
  # through their own forms. The rest are selects with hook payloads. Region
  # section switches push through the dedicated `shell_section` event.
  @radio_fields ~w(layout sidebar_position header footer collapse_mode)
  @switch_fields ~w(dividers outline sidebar_resizable aside_resizable sticky_header banner split_bar sidebar_header sidebar_footer)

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
    refute has_element?(view, ~s(#shell-split-bar[checked]))

    # Sections that are off disable their controls: the sidebar selects carry
    # the disabled hook while the header selects stay enabled.
    assert has_element?(view, ~s(#shell-sidebar-size[data-disabled]))
    refute has_element?(view, ~s(#shell-header-surface[data-disabled]))

    # Dividers and outline remain switches: the checkbox carries the on value
    # and a hidden mirror carries the off value, so the form always submits.
    assert has_element?(view, ~s([data-element="switch"] input[name="dividers"][checked]))

    # `content` is set by presets, not directly editable in the drawer, and
    # `rails` is driven by the sidebar/aside section switches covered above.
    # Nav rail and icon-only are preset features too: they stay valid config
    # (URL round-trip, props, snippet) but carry no drawer control.
    for field <- ShellPlayground.fields() -- [:content, :rails, :navlist_rail, :navlist_icon_only] do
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

    # The rail interaction switches render the resize handles; the mini rail
    # folds into the mode radio.
    set_setting(view, "shell-sidebar-resizable", "true")
    assert has_element?(view, ~s(#playground-shell [data-part="sidebar-resize-handle"]))

    set_setting(view, "shell-aside-resizable", "true")
    assert has_element?(view, ~s(#playground-shell [data-part="aside-resize-handle"]))

    set_setting(view, "shell-collapse-mode", "mini")
    assert has_element?(view, ~s(#playground-shell[data-collapse-mode="mini"]))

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

  test "collapse_mode push renders the push hook and a non-modal sidebar drawer", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    set_section(view, "section_sidebar", true)

    # Overlay is the default: the sidebar drawer is modal.
    assert has_element?(view, ~s(#playground-shell[data-collapse-mode="overlay"]))
    assert has_element?(view, ~s(#playground-shell [data-part="sidebar"][data-modal]))

    payload = set_setting(view, "shell-collapse-mode", "push")
    assert payload["collapse_mode"] == "push"
    assert has_element?(view, ~s(#playground-shell[data-collapse-mode="push"]))
    refute has_element?(view, ~s(#playground-shell [data-part="sidebar"][data-modal]))

    # The mode control disables when the sidebar never becomes a drawer.
    set_setting(view, "shell-collapse", "never")
    assert has_element?(view, ~s(fieldset[disabled] input[name="collapse_mode"]))
  end

  test "collapse_mode mini renders the mini hook and a non-modal sidebar drawer", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    set_section(view, "section_sidebar", true)

    payload = set_setting(view, "shell-collapse-mode", "mini")
    assert payload["collapse_mode"] == "mini"
    assert has_element?(view, ~s(#playground-shell[data-collapse-mode="mini"]))
    refute has_element?(view, ~s(#playground-shell [data-part="sidebar"][data-modal]))

    # The mode radio carries the three collapse behaviors.
    assert has_element?(view, ~s(input[name="collapse_mode"][value="overlay"]))
    assert has_element?(view, ~s(input[name="collapse_mode"][value="push"]))
    assert has_element?(view, ~s(input[name="collapse_mode"][value="mini"]))

    # Mini mode shows the client-side mini rail toggle in the header.
    assert has_element?(
             view,
             ~s(#shell-mini-toggle[data-shell-mini-toggle][aria-label="Toggle mini rail"][data-variant="ghost"])
           )

    assert has_element?(
             view,
             ~s(#shell-mini-toggle [data-shell-mini-icon])
           )

    # The drawer toggle is also always ghost variant.
    assert has_element?(
             view,
             ~s([data-drawer-toggle="playground-shell-sidebar"][data-variant="ghost"])
           )

    # Switching back to overlay drops the mini toggle again.
    set_setting(view, "shell-collapse-mode", "overlay")
    refute has_element?(view, "#shell-mini-toggle")
  end

  test "navlist props reach the preview navlist", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell?rails=sidebar")

    # Defaults: size is always rendered, rail and icon-only are absent.
    assert has_element?(view, ~s|#playground-shell [data-element="navlist"][data-size="md"]|)
    refute has_element?(view, ~s|#playground-shell [data-element="navlist"][data-rail]|)
    refute has_element?(view, ~s|#playground-shell [data-element="navlist"][data-icon-only]|)

    set_setting(view, "shell-navlist-size", "lg")
    assert has_element?(view, ~s|#playground-shell [data-element="navlist"][data-size="lg"]|)

    # Rail and icon-only carry no drawer control — presets set them, and they
    # still arrive through the URL like any config field.
    {:ok, view, _html} =
      live(conn, ~p"/playground/shell?rails=sidebar&navlist_rail=true&navlist_icon_only=true")

    assert has_element?(view, ~s|#playground-shell [data-element="navlist"][data-rail]|)
    assert has_element?(view, ~s|#playground-shell [data-element="navlist"][data-icon-only]|)
  end

  test "the mode radio form round-trips between all three modes", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell?rails=sidebar&collapse_mode=mini")

    # Drive the real form the way a browser click pushes it, _target included.
    for {mode, expected_params} <- [
          {"overlay", %{"rails" => "sidebar"}},
          {"push", %{"rails" => "sidebar", "collapse_mode" => "push"}},
          {"mini", %{"rails" => "sidebar", "collapse_mode" => "mini"}}
        ] do
      view
      |> form("#shell-collapse-mode-form")
      |> render_change(%{"_target" => ["collapse_mode"], "collapse_mode" => mode})

      assert patch_params(assert_patch(view)) == expected_params
      assert has_element?(view, ~s(#playground-shell[data-collapse-mode="#{mode}"]))
    end
  end

  test "a stale sidebar_collapsed URL param is ignored and cleaned", %{conn: conn} do
    # URLs from before the mini rail folded into the mode radio must not
    # force the manual collapsed state over the mode.
    {:ok, view, _html} =
      live(conn, ~p"/playground/shell?rails=sidebar&sidebar_collapsed=true")

    refute has_element?(view, ~s(#playground-shell[data-sidebar-collapsed]))
    assert has_element?(view, ~s(#playground-shell[data-collapse-mode="overlay"]))

    # The config self-heals: the share URL no longer carries the stale param.
    share_url = view |> element("#shell-code-url") |> render()
    assert share_url =~ "playground/shell?rails=sidebar"
    refute share_url =~ "sidebar_collapsed"
  end

  test "the drawer toggle follows the sidebar position", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    set_section(view, "section_sidebar", true)
    toggle = ~s([data-drawer-toggle="playground-shell-sidebar"])

    # A start sidebar keeps the toggle on the header's leading brand side.
    assert has_element?(view, ~s([data-part="brand"] #{toggle}))
    refute has_element?(view, ~s([data-part="actions"] #{toggle}))

    set_setting(view, "shell-sidebar-position", "end")

    # An end sidebar moves the toggle to the header's trailing actions side.
    refute has_element?(view, ~s([data-part="brand"] #{toggle}))
    assert has_element?(view, ~s([data-part="actions"] #{toggle}))
  end

  test "split bar aligns the sidebar header cell with the header bar", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    # The control needs a rail to host the cell.
    assert has_element?(view, ~s(#shell-split-bar[disabled]))

    set_section(view, "section_sidebar", true)
    refute has_element?(view, ~s(#shell-split-bar[disabled]))

    # The header height is constant across configurations, so enabling the
    # split bar never resizes the bar.
    assert has_element?(
             view,
             ~s{#playground-shell[style*="--fl-header-height: 3.5rem"]}
           )

    payload = set_setting(view, "shell-split-bar", "true")
    assert payload["split_bar"] == "true"

    # The rail spawns its header cell carrying the brand.

    cell = ~s(#playground-shell [data-part="sidebar"] [data-part="header"])
    assert has_element?(view, cell)

    document = view |> render() |> LazyHTML.from_fragment()
    assert document |> LazyHTML.query(cell) |> LazyHTML.text() =~ "BoxInc"

    # The brand moves from the header bar into the rail cell.
    brand = ~s(#playground-shell [data-part="brand"])
    refute document |> LazyHTML.query(brand) |> LazyHTML.text() =~ "BoxInc"

    # The cell's hairline continues the bar's border and follows Outline.
    cell_border = ~s([data-part="sidebar"] [data-part="header"].fl-border-b)
    assert has_element?(view, cell_border)

    set_setting(view, "shell-outline", "false")
    refute has_element?(view, cell_border)
    set_setting(view, "shell-outline", "true")

    # An external bar has nothing to align with: the cell stays out and the
    # control disables, while the config value is kept.
    set_setting(view, "shell-header", "external")
    assert has_element?(view, ~s(#shell-split-bar[disabled]))
    refute has_element?(view, cell)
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

  test "the sidebar header and footer switches pin regions around the nav", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    header = ~s(#playground-shell [data-part="sidebar"] [data-part="header"])
    footer = ~s(#playground-shell [data-part="sidebar"] [data-part="footer"])

    # The controls need a rail, and the regions stay out by default.
    assert has_element?(view, ~s(#shell-sidebar-header[disabled]))
    assert has_element?(view, ~s(#shell-sidebar-footer[disabled]))
    refute has_element?(view, header)
    refute has_element?(view, footer)

    set_section(view, "section_sidebar", true)
    refute has_element?(view, ~s(#shell-sidebar-header[disabled]))

    assert set_setting(view, "shell-sidebar-header", "true") == %{
             "rails" => "sidebar",
             "sidebar_header" => "true"
           }

    assert has_element?(view, ~s(#playground-shell[data-sidebar-header]))
    assert has_element?(view, header)

    document = view |> render() |> LazyHTML.from_fragment()
    assert document |> LazyHTML.query(header) |> LazyHTML.text() =~ "BoxInc"

    assert set_setting(view, "shell-sidebar-footer", "true") == %{
             "rails" => "sidebar",
             "sidebar_header" => "true",
             "sidebar_footer" => "true"
           }

    assert has_element?(view, ~s(#playground-shell[data-sidebar-footer]))
    assert has_element?(view, footer)

    document = view |> render() |> LazyHTML.from_fragment()
    assert document |> LazyHTML.query(footer) |> LazyHTML.text() =~ "John Doe"

    # The snippet carries both slots.
    snippet = snippet_text(view)
    assert snippet =~ "<:sidebar_header>"
    assert snippet =~ "<:sidebar_footer>"

    # The split bar takes the header slot over: the switch disables and the
    # brand row yields to the split cell, config value kept.
    set_setting(view, "shell-split-bar", "true")
    assert has_element?(view, ~s(#shell-sidebar-header[disabled]))
    assert has_element?(view, ~s(#playground-shell[data-sidebar-header]))

    document = view |> render() |> LazyHTML.from_fragment()
    assert document |> LazyHTML.query(header) |> LazyHTML.text() =~ "BoxInc"
    assert has_element?(view, ~s([data-part="sidebar"] [data-part="header"].fl-border-b))
  end
end
