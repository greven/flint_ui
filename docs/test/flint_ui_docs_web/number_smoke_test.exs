defmodule FlintUIDocsWeb.NumberSmokeTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "number page renders the usage, ticker, roll, and Localize examples", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/number")

    assert has_element?(view, "#usage-number-basic [data-element='number']")
    assert has_element?(view, "#usage-number-basic [data-part='value']")

    assert has_element?(
             view,
             "#usage-number-ticker [data-element='number'][data-animate='ticker']"
           )

    assert has_element?(view, "#usage-number-roll [data-element='number'][data-animate='roll']")
    assert has_element?(view, "#usage-number-ticker [data-preview-actions] button")
    assert has_element?(view, "#example-number-localize-preview-setup")
    assert has_element?(view, "#api")
    assert has_element?(view, "#setup")
  end

  test "number css tab renders its contract", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/number?tab=css")

    assert has_element?(view, "#css-parts")
    assert has_element?(view, "#css-variables")
  end
end
