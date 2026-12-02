defmodule FlintUIDocsWeb.MenuMarkSmokeTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "menu mark page renders the states and composition examples", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/menu_mark")

    assert has_element?(
             view,
             "#usage-menu-mark-basic [data-element='menu_mark'] [data-part='bar']"
           )

    assert has_element?(
             view,
             "#usage-menu-mark-states [data-state='closed'] [data-element='menu_mark']"
           )

    assert has_element?(
             view,
             "#usage-menu-mark-states [data-state='open'] [data-element='menu_mark']"
           )

    assert has_element?(view, "#api")
    assert has_element?(view, "#setup")
  end

  test "menu mark css tab renders its contract", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/menu_mark?tab=css")

    assert has_element?(view, "#css-parts")
    assert has_element?(view, "#css-variables")
  end
end
