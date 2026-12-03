defmodule FlintUIDocsWeb.SelectSmokeTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "the server search demo is a real nested LiveView", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/select")

    child = find_live_child(view, "select-server-search-demo")

    assert has_element?(child, "#select-server-search-country[data-element='select']")

    assert has_element?(
             child,
             "#select-server-search-country-listbox [role='option']",
             "Portugal"
           )

    child
    |> element("#select-server-search-country")
    |> render_hook("search_countries", %{"query" => "united"})

    html = render_async(child, 1_000)

    assert html =~ "United States"
    assert html =~ "United Kingdom"
    refute html =~ "Portugal"
  end
end
