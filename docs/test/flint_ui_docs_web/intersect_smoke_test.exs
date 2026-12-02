defmodule FlintUIDocsWeb.IntersectSmokeTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "intersection observer page renders the usage example", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/intersect")

    assert has_element?(
             view,
             "#usage-intersect-basic [data-element='intersect']"
           )

    assert has_element?(
             view,
             "#usage-intersect-reveal [data-element='intersect'] .docs-intersection-child"
           )

    assert has_element?(view, "#api")
    assert has_element?(view, "#setup")
  end

  test "intersection observer css tab renders its contract", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/intersect?tab=css")

    assert has_element?(view, "#css-parts")
    assert has_element?(view, "#css-variables")
  end
end
