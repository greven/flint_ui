defmodule FlintUIDocsWeb.RelativeTimeSmokeTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "relative time page renders the usage examples", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/relative_time")

    assert has_element?(
             view,
             "#usage-relative-time-basic [data-element='relative_time']"
           )

    assert has_element?(view, "#api")
    assert has_element?(view, "#setup")
  end

  test "relative time css tab renders its contract", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/relative_time?tab=css")

    assert has_element?(view, "#css-parts")
    assert has_element?(view, "#css-variables")
  end
end
