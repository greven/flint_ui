defmodule FlintUIDocsWeb.ComponentLiveTest do
  use FlintUIDocsWeb.ConnCase

  import Phoenix.LiveViewTest

  test "the catalog publishes only Button and its navigation", %{conn: conn} do
    {:ok, view, html} = live(conn, "/docs/components")

    assert has_element?(view, "main h1", "Components")
    assert has_element?(view, "#component-button[data-component=\"button\"]")
    assert has_element?(view, "#component-button h2", "Button")
    refute html =~ "/docs/components/modal"

    assert has_element?(
             view,
             ~s(#guide-navigation a[href="/docs/components"][aria-current="page"])
           )

    assert has_element?(view, ~s(#guide-navigation a[href="/docs/components/button"]))
  end

  test "the Button page renders canonical prose and generic reference tables", %{conn: conn} do
    {:ok, view, html} = live(conn, "/docs/components/button")

    assert has_element?(view, "main h1", "Button")
    assert has_element?(view, "[data-component-document=\"button\"]")
    assert has_element?(view, "h2#module-examples", "Examples")
    assert has_element?(view, "h2#module-accessibility", "Accessibility")
    assert has_element?(view, "h2#module-keyboard", "Keyboard")

    keyboard_ids =
      html
      |> LazyHTML.from_document()
      |> LazyHTML.query("h2#module-keyboard")
      |> LazyHTML.attribute("id")

    assert keyboard_ids == ["module-keyboard"]

    for reference <- [
          "keyboard",
          "styled-attrs",
          "styled-slots",
          "base-attrs",
          "base-slots",
          "parts",
          "part-attrs",
          "states",
          "styled-css-vars"
        ] do
      assert has_element?(view, ~s(table[data-reference="#{reference}"]))
    end

    assert has_element?(view, "[data-reference-section=\"theme\"]")
    assert has_element?(view, "[data-theme-primitives]", "control")
    assert html =~ "data-variant"
    assert html =~ "--fl-control-color"

    code =
      html
      |> LazyHTML.from_document()
      |> LazyHTML.query("pre code")
      |> LazyHTML.text()

    assert code =~ ~s(<.button phx-click="save">Save</.button>)
  end

  test "relations to components outside the pilot are plain text", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button")

    assert has_element?(view, ~s([data-relation="related"]), "Group")
    assert has_element?(view, ~s([data-relation="dependencies"]), "Icon")
    refute has_element?(view, ~s(a[href="/docs/components/group"]))
    refute has_element?(view, ~s(a[href="/docs/components/icon"]))
  end

  test "catalog navigation renders the component page", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components")

    {:ok, destination, _html} =
      view
      |> element(~s(#component-button a[href="/docs/components/button"]))
      |> render_click()
      |> follow_redirect(conn, "/docs/components/button")

    assert has_element?(destination, "main h1", "Button")
  end

  test "component routes outside the pilot and legacy URLs are not published", %{conn: conn} do
    for path <- [
          "/docs/components/modal",
          "/docs/components/not-a-component",
          "/components",
          "/components/button"
        ] do
      assert %{status: 404} = get(conn, path)
    end
  end
end
