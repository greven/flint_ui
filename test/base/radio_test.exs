defmodule FlintUI.Base.RadioTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" />
      """
    end

    def checked(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" checked />
      """
    end

    def states(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" disabled required />
      """
    end

    def described(assigns) do
      ~H"""
      <.radio
        id="plan-pro"
        name="plan"
        value="pro"
        label="Pro"
        sublabel="Recommended"
        description="Choose carefully."
        errors={["pick a plan"]}
      />
      """
    end

    def inner_block(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Ignored">
        <strong data-test="custom-label">Pro plan</strong>
      </.radio>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="radio"])
  @control ~s([data-part="control"])

  test "renders the root, label, indicator, and native control" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @root) == 1
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.attr(document, @root, "data-disabled") == nil
    assert TestDOM.attr(document, @root, "data-invalid") == nil
    assert TestDOM.attr(document, @root, "data-required") == nil

    # The label wraps the native input and points at it with for.
    assert TestDOM.attr(document, ~s([data-part="label"]), "for") == "plan-pro"
    assert TestDOM.count(document, ~s([data-part="label"] #{@control})) == 1

    # The decorative indicator hides from assistive technology.
    assert TestDOM.attr(document, ~s([data-part="indicator"]), "aria-hidden") == "true"

    assert TestDOM.attr(document, @control, "type") == "radio"
    assert TestDOM.attr(document, @control, "id") == "plan-pro"
    assert TestDOM.attr(document, @control, "name") == "plan"
    assert TestDOM.attr(document, @control, "value") == "pro"
    assert TestDOM.attr(document, @control, "checked") == nil
    assert TestDOM.text(document, ~s([data-part="label_text"])) == "Pro"
  end

  test "checked sets the selected state on the native control" do
    document = render(&TestComponent.checked/1)

    assert TestDOM.attr(document, @control, "checked") == ""
  end

  test "disabled and required map to data hooks and native attributes" do
    document = render(&TestComponent.states/1)

    assert TestDOM.attr(document, @root, "data-disabled") == ""
    assert TestDOM.attr(document, @root, "data-required") == ""
    assert TestDOM.attr(document, @control, "disabled") == ""
    assert TestDOM.attr(document, @control, "required") == ""
  end

  test "description and errors are linked with aria-describedby" do
    document = render(&TestComponent.described/1)

    assert TestDOM.attr(document, @root, "data-invalid") == ""
    assert TestDOM.attr(document, @control, "aria-invalid") == "true"

    assert TestDOM.attr(document, @control, "aria-describedby") ==
             "plan-pro-description plan-pro-error-1"

    assert TestDOM.text(document, ~s([data-part="description"])) == "Choose carefully."
    assert TestDOM.attr(document, ~s([data-part="description"]), "id") == "plan-pro-description"
    assert TestDOM.text(document, ~s([data-part="sublabel"])) == "Recommended"

    assert TestDOM.count(document, ~s([data-part="error"])) == 1
    assert TestDOM.attr(document, ~s([data-part="error"]), "id") == "plan-pro-error-1"
    assert TestDOM.text(document, ~s([data-part="error"])) =~ "pick a plan"
    assert TestDOM.attr(document, ~s([data-part="error_icon"]), "aria-hidden") == "true"
  end

  test "the inner block replaces the label content" do
    document = render(&TestComponent.inner_block/1)

    assert TestDOM.count(document, ~s([data-part="label_text"] [data-test="custom-label"])) == 1
    assert TestDOM.text(document, ~s([data-part="label_text"])) =~ "Pro plan"
  end
end
