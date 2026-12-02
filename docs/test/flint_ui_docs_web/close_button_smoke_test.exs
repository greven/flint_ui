defmodule FlintUIDocsWeb.CloseButtonSmokeTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "close button page renders the usage and label examples", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/close_button")

    assert has_element?(
             view,
             "#usage-close-button-basic [data-element='close_button'][data-size='xs']"
           )

    assert has_element?(
             view,
             "#usage-close-button-basic [data-element='close_button'][aria-label='Dismiss deploy preview']"
           )

    assert has_element?(
             view,
             "#usage-close-button-label [data-element='close_button'][aria-label='Close settings']"
           )

    assert has_element?(view, "#api")
    assert has_element?(view, "#setup")
  end

  test "close button css tab renders its contract", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/close_button?tab=css")

    assert has_element?(view, "#css-parts")
    assert has_element?(view, "#css-variables")
  end
end
