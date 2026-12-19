defmodule FlintUIDocsWeb.ThemesLiveTest do
  use FlintUIDocsWeb.ConnCase

  import Phoenix.LiveViewTest

  test "renders the semantic icon set picker", %{conn: conn} do
    {:ok, view, html} = live(conn, ~p"/themes")

    assert html =~ ~s(id="theme-preview")
    assert has_element?(view, "#theme-preview-bar")
    assert has_element?(view, "#themes-icon-set")
    assert has_element?(view, ~s(#themes-icon-set input[type="hidden"][value="lucide"]))
    assert has_element?(view, ~s([data-element="icon"][class~="fl-icon-key"]))

    view
    |> render_hook("themes_icon_set", %{"value" => "heroicons"})

    assert has_element?(view, ~s(#themes-icon-set input[type="hidden"][value="heroicons"]))

    view
    |> render_hook("themes_icon_set", %{"value" => "phosphor"})

    assert has_element?(view, ~s(#themes-icon-set input[type="hidden"][value="phosphor"]))
  end
end
