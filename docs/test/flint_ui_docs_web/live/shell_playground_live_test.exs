defmodule FlintUIDocsWeb.ShellPlaygroundLiveTest do
  use FlintUIDocsWeb.ConnCase

  import Phoenix.LiveViewTest

  alias FlintUIDocs.ShellPlayground

  defp set_setting(view, id, value) do
    render_hook(view, "shell_setting", %{"id" => id, "value" => value})
    assert_push_event(view, "shell_apply", payload)
    payload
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
    assert has_element?(view, ~s(#shell-playground[data-shell-from-url="false"]))
    assert has_element?(view, "#shell-playground[data-shell-fields]")

    # The controls float over the preview instead of disrupting it.
    assert has_element?(view, "#shell-floating-bar")
    assert has_element?(view, ~s(#shell-back-to-docs[href="/"]))
    assert has_element?(view, "#shell-view-code")
    assert has_element?(view, ~s(#shell-settings-trigger[data-drawer-toggle="shell-settings"]))

    assert has_element?(view, "#shell-reset[disabled]")

    # The preset select sits at the top of the settings drawer; the default
    # config matches no preset, so it shows Custom.
    assert has_element?(view, "#shell-preset")
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="custom"]))

    for %{id: id, label: label} <- ShellPlayground.presets() do
      assert has_element?(view, ~s(#shell-preset [data-part="option"][data-value="#{id}"])), label
    end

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
    assert has_element?(view, ~s(#shell-layout input[type="hidden"][value="page"]))
    assert has_element?(view, ~s(#shell-measure input[type="hidden"][value="fluid"]))
    assert has_element?(view, ~s(#shell-rails input[type="hidden"][value="none"]))
    assert has_element?(view, ~s(#shell-gap input[type="hidden"][value="none"]))
    assert has_element?(view, ~s(#shell-collapse input[type="hidden"][value="lg"]))
    assert has_element?(view, ~s(#shell-header input[type="hidden"][value="true"]))

    for field <- ShellPlayground.fields() do
      id = "shell-#{field |> Atom.to_string() |> String.replace("_", "-")}"
      assert has_element?(view, "##{id}"), "missing control for #{field}"
    end

    assert has_element?(view, ~s(#shell-settings[data-element="drawer"]))

    refute has_element?(view, ~s(#shell-settings[data-modal]))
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

    # Invalid values are ignored.
    render_hook(view, "shell_setting", %{"id" => "shell-layout", "value" => "grid"})
    refute_push_event(view, "shell_apply", _)
    assert has_element?(view, ~s(#playground-shell[data-layout="app"]))

    render_hook(view, "shell_setting", %{"id" => "shell-nope", "value" => "app"})
    refute_push_event(view, "shell_apply", _)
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

  test "applies a preset from the drawer select", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "inbox"})

    assert_push_event(view, "shell_apply", payload)
    assert payload["layout"] == "app"
    assert payload["rails"] == "sidebar"
    assert payload["sidebar_position"] == "end"
    assert payload["collapse"] == "always"

    assert has_element?(
             view,
             ~s(#playground-shell[data-layout="app"][data-sidebar-position="end"][data-collapse="always"][data-sidebar])
           )

    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="inbox"]))
    refute has_element?(view, ~s(#shell-reset[disabled]))

    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "marketing"})
    assert_push_event(view, "shell_apply", _)

    assert has_element?(view, "#playground-bar")
    refute has_element?(view, ~s(#playground-shell[data-sidebar]))
    assert has_element?(view, ~s(#playground-shell[data-inset="main"]))

    # Editing a control after a preset turns the select to Custom.
    set_setting(view, "shell-gap", "lg")
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="custom"]))

    # Selecting Custom itself is a no-op.
    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "custom"})
    refute_push_event(view, "shell_apply", _)

    view |> element("#shell-reset") |> render_click()
    assert has_element?(view, ~s(#playground-shell[data-layout="page"]))
    refute has_element?(view, ~s(#playground-shell[data-sidebar]))
    assert has_element?(view, ~s(#shell-reset[disabled]))
    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="custom"]))
  end

  test "restores the config from URL params", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/playground/shell?preset=docs")

    assert has_element?(view, ~s(#shell-playground[data-shell-from-url="true"]))
    assert has_element?(view, ~s(#playground-shell[data-container][data-sidebar]))

    assert has_element?(
             view,
             ~s(#playground-shell [data-part="header"][class~="fl-sticky"])
           )

    assert has_element?(view, ~s(#shell-preset input[type="hidden"][value="docs"]))

    {:ok, view, _html} =
      live(conn, "/playground/shell?layout=app&gap=lg&footer=true&rails=aside")

    assert has_element?(view, ~s(#playground-shell[data-layout="app"][data-gap="lg"][data-aside]))
    assert has_element?(view, ~s(#playground-shell [data-part="footer"]))
    refute has_element?(view, ~s(#playground-shell[data-sidebar]))

    {:ok, view, _html} = live(conn, "/playground/shell?preset=nope&layout=grid")
    assert has_element?(view, ~s(#playground-shell[data-layout="page"]))
    refute has_element?(view, ~s(#playground-shell[data-sidebar]))
  end

  test "restores stored settings pushed by the client hook", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    render_hook(view, "shell_restore", %{
      "layout" => "app",
      "rails" => "both",
      "gap" => "sm",
      "bogus" => "ignored"
    })

    assert_push_event(view, "shell_apply", payload)
    assert payload["layout"] == "app"
    assert payload["rails"] == "both"

    assert has_element?(
             view,
             ~s(#playground-shell[data-layout="app"][data-sidebar][data-aside][data-gap="sm"])
           )
  end

  test "generates a share URL that round-trips the config", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    # The defaults are not a preset, so every field is encoded.
    uri = share_uri(view)
    assert uri.path == "/playground/shell"
    params = URI.decode_query(uri.query)
    assert params["layout"] == "page"
    assert params["measure"] == "fluid"
    refute Map.has_key?(params, "preset")

    {:ok, view, _html} = live(conn, "/playground/shell?" <> uri.query)
    assert has_element?(view, ~s(#playground-shell[data-layout="page"]))

    # An exact preset match encodes as just the preset param.
    {:ok, view, _html} = live(conn, ~p"/playground/shell")
    render_hook(view, "shell_preset", %{"id" => "shell-preset", "value" => "dashboard"})
    assert_push_event(view, "shell_apply", _)

    uri = share_uri(view)
    assert URI.decode_query(uri.query) == %{"preset" => "dashboard"}

    {:ok, view, _html} = live(conn, "/playground/shell?" <> uri.query)

    assert has_element?(
             view,
             ~s(#playground-shell[data-layout="app"][data-sidebar][data-aside][data-gap="sm"])
           )

    # A customized preset encodes the full config and still round-trips.
    set_setting(view, "shell-gap", "lg")
    uri = share_uri(view)
    params = URI.decode_query(uri.query)
    assert params["gap"] == "lg"
    refute Map.has_key?(params, "preset")

    {:ok, view, _html} = live(conn, "/playground/shell?" <> uri.query)
    assert has_element?(view, ~s(#playground-shell[data-layout="app"][data-gap="lg"]))
  end

  test "renders the HEEx snippet for the current config", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/playground/shell")

    snippet = snippet_text(view)
    assert snippet =~ ~s(<.shell id="app-shell">)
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
