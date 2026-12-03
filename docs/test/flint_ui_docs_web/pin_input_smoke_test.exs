defmodule FlintUIDocsWeb.PinInputSmokeTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "pin input page renders the basic example and controls", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/pin_input")

    assert has_element?(
             view,
             "#usage-pin-input-basic [data-element='pin_input'][data-size='md'][data-radius='md'][data-color='primary']"
           )

    assert has_element?(view, "#usage-pin-input-basic [data-part='label']", "Verification code")

    assert has_element?(
             view,
             "#usage-pin-input-basic [data-part='input'][aria-label='Character 1 of 4']"
           )

    assert has_element?(
             view,
             "#usage-pin-input-basic input[type='hidden'][name='code']"
           )

    view
    |> element("#usage-pin-input-basic-controls")
    |> render_change(%{"size" => "lg", "radius" => "xl", "color" => "danger"})

    assert has_element?(
             view,
             "#usage-pin-input-basic [data-element='pin_input'][data-size='lg'][data-radius='xl'][data-color='danger']"
           )
  end

  test "pin input length and type examples render their cells", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/pin_input")

    assert has_element?(
             view,
             "#usage-pin-input-length [data-element='pin_input'][data-length='6'] [data-part='input'][aria-label='Character 6 of 6']"
           )

    assert has_element?(
             view,
             "#usage-pin-input-length [data-element='pin_input'][data-length='8'] [data-part='input'][aria-label='Character 8 of 8']"
           )

    assert has_element?(
             view,
             "#usage-pin-input-type [data-element='pin_input'][data-type='numeric'] [data-part='input'][inputmode='numeric']"
           )

    assert has_element?(
             view,
             "#usage-pin-input-type [data-element='pin_input'][data-type='regex'][data-pattern='[0-3]']"
           )
  end

  test "pin input mask and one-time code examples render", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/pin_input")

    assert has_element?(
             view,
             "#usage-pin-input-mask [data-element='pin_input'][data-mask] [data-part='input'][type='password']"
           )

    assert has_element?(
             view,
             "#usage-pin-input-one-time-code [data-part='input'][autocomplete='one-time-code']"
           )
  end

  test "pin input validation and state examples render", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/pin_input")

    assert has_element?(
             view,
             "#usage-pin-input-validation [data-element='pin_input'][data-invalid] [data-part='input'][aria-invalid='true']"
           )

    assert has_element?(view, "#pin-validation-example-error-1", "is invalid")

    assert has_element?(
             view,
             "#usage-pin-input-states [data-element='pin_input'][data-disabled] [data-part='input'][disabled]"
           )

    assert has_element?(
             view,
             "#usage-pin-input-states [data-element='pin_input'][data-readonly] [data-part='input'][readonly]"
           )

    assert has_element?(
             view,
             "#usage-pin-input-states [data-element='pin_input'][data-required] [data-part='input'][required]"
           )
  end

  test "pin input field example derives from the form", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/pin_input")

    assert has_element?(
             view,
             "#usage-pin-input-field form#pin-field-form input[type='hidden'][name='user[code]']"
           )

    assert has_element?(
             view,
             "#usage-pin-input-field [data-part='input'][id='pin-field-form_code-1']"
           )
  end
end
