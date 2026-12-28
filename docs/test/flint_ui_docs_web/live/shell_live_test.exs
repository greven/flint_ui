defmodule FlintUIDocsWeb.ShellLiveTest do
  use FlintUIDocsWeb.ConnCase

  import Phoenix.LiveViewTest

  alias FlintUIDocs.ShellPlayground

  # Choice fields render as native radio groups and boolean fields as switches;
  # both push through their form, so `_target` arrives as the keyspace list
  # `[field]`. The rest are selects with hook payloads.
  @radio_fields ~w(layout sidebar_position sidebar_surface)
  @switch_fields ~w(dividers outline banner header external_bar footer sticky_header)

  defp set_setting(view, id, value) do
    render_hook(view, "shell_setting", setting_params(id, value))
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

    # The select at the top of the settings drawer offers Default and Custom;
    # the default config shows Default.
    assert has_element?(view, "#shell-preset")
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="default"]))
    assert has_element?(view, ~s(#shell-preset [data-part="option"][data-value="default"]))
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
    assert has_element?(view, ~s(#shell-rails input[type="hidden"][value="none"]))
    assert has_element?(view, ~s(#shell-gap input[type="hidden"][value="none"]))
    assert has_element?(view, ~s(#shell-collapse input[type="hidden"][value="lg"]))

    # Boolean fields are switches: the checkbox carries the on value and a
    # hidden mirror carries the off value, so the form always submits a value.
    assert has_element?(
             view,
             ~s([data-element="switch"] input[name="header"][value="true"][checked])
           )

    assert has_element?(view, ~s{[data-element="switch"] input[name="banner"]:not([checked])})
    assert has_element?(view, ~s(input[type="hidden"][name="banner"][value="false"]))

    for field <- ShellPlayground.fields() do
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

    set_setting(view, "shell-rails", "both")
    assert has_element?(view, ~s(#playground-shell[data-sidebar]))
    assert has_element?(view, ~s(#playground-shell[data-aside]))
    assert has_element?(view, ~s(#playground-shell [data-part="sidebar"]))
    assert has_element?(view, ~s(#playground-shell [data-part="aside"]))

    set_setting(view, "shell-sidebar-position", "end")
    assert has_element?(view, ~s(#playground-shell[data-sidebar-position="end"]))

    set_setting(view, "shell-sidebar-size", "sm")
    assert has_element?(view, ~s(#playground-shell[data-sidebar-size="sm"]))

    set_setting(view, "shell-gap", "lg")
    assert has_element?(view, ~s(#playground-shell[data-gap="lg"]))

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

    set_setting(view, "shell-footer", "true")
    assert has_element?(view, ~s(#playground-shell [data-part="footer"]))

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

  test "an external bar renders above the shell and replaces the header slot", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    set_setting(view, "shell-external-bar", "true")

    assert has_element?(view, "#playground-bar[data-element='header']")
    refute has_element?(view, ~s(#playground-shell [data-part="column"] > [data-part="header"]))

    # The bar spans over the rails: it renders before the shell root.
    html = render(view)

    assert :binary.match(html, "playground-bar") |> elem(0) <
             :binary.match(html, "playground-shell") |> elem(0)

    set_setting(view, "shell-external-bar", "false")
    refute has_element?(view, "#playground-bar")

    assert has_element?(
             view,
             ~s(#playground-shell [data-part="column"] > [data-part="header"])
           )
  end

  test "the preset select switches between Default and Custom", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    # Editing a control turns the select to Custom and enables reset.
    set_setting(view, "shell-layout", "app")
    assert has_element?(view, ~s(#playground-shell[data-layout="app"]))
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="custom"]))
    refute has_element?(view, ~s(#shell-reset[disabled]))

    # Selecting Custom itself is a no-op.
    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "custom"})
    refute_patched(view)

    # Selecting Default restores the defaults and patches a clean URL.
    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "default"})
    assert assert_patch(view) == "/playground/shell"

    assert has_element?(view, ~s(#playground-shell[data-layout="page"]))
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="default"]))
    assert has_element?(view, ~s(#shell-reset[disabled]))

    # Selecting Default again is a no-op.
    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "default"})
    refute_patched(view)

    # The reset button does the same.
    set_setting(view, "shell-gap", "lg")
    view |> element("#shell-reset") |> render_click()
    assert assert_patch(view) == "/playground/shell"
    assert has_element?(view, ~s(#playground-shell[data-layout="page"]))
    assert has_element?(view, ~s(#shell-reset[disabled]))
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="default"]))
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
      live(conn, "/playground/shell?layout=app&gap=lg&footer=true&rails=aside")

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
    set_setting(view, "shell-rails", "sidebar")
    set_setting(view, "shell-sidebar-position", "end")

    snippet = snippet_text(view)
    assert snippet =~ ~s(layout="app")
    assert snippet =~ ~s(sidebar_position="end")
    assert snippet =~ ~s(data-drawer-toggle="app-shell-sidebar")
    assert snippet =~ "<:sidebar>"

    set_setting(view, "shell-external-bar", "true")
    snippet = snippet_text(view)
    assert snippet =~ ~s(<.header id="app-bar")
    refute snippet =~ "<:header>"
  end
end
