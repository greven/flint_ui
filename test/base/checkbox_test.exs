defmodule FlintUI.Base.CheckboxTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="I accept the terms" />
      """
    end

    def checked(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="Terms" checked />
      """
    end

    def indeterminate(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="Terms" indeterminate />
      """
    end

    def with_sublabel(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="Terms" sublabel="Recommended" />
      """
    end

    def disabled(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="Terms" disabled required />
      """
    end

    def with_errors(assigns) do
      ~H"""
      <.checkbox
        id="terms"
        name="terms"
        label="Terms"
        description="The small print."
        errors={["must be accepted"]}
      />
      """
    end

    def no_mirror(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="Terms" unchecked_value={nil} />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the root, label, indicator, and native control" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="checkbox"])
    control = ~s([data-part="control"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, ~s([data-part="label"]), "for") == "terms"
    assert TestDOM.text(document, ~s([data-part="label"])) =~ "I accept the terms"
    assert TestDOM.attr(document, ~s([data-part="indicator"]), "aria-hidden") == "true"
    assert TestDOM.attr(document, control, "type") == "checkbox"
    assert TestDOM.attr(document, control, "id") == "terms"
    assert TestDOM.attr(document, control, "name") == "terms"
    assert TestDOM.attr(document, control, "value") == "true"
    assert TestDOM.empty?(document, ~s(#{control}[checked]))
  end

  test "renders the hidden unchecked mirror" do
    document = render(&TestComponent.default/1)
    hidden = ~s(input[type="hidden"])

    assert TestDOM.attr(document, hidden, "name") == "terms"
    assert TestDOM.attr(document, hidden, "value") == "false"
  end

  test "unchecked_value nil omits the hidden mirror" do
    document = render(&TestComponent.no_mirror/1)

    assert TestDOM.empty?(document, ~s(input[type="hidden"]))
  end

  test "checked sets the native checked attribute" do
    document = render(&TestComponent.checked/1)

    assert TestDOM.attr(document, ~s([data-part="control"]), "checked") == ""
  end

  test "indeterminate is a data hook and does not check the box" do
    document = render(&TestComponent.indeterminate/1)
    control = ~s([data-part="control"])

    assert TestDOM.attr(document, control, "data-indeterminate") == "true"
    assert TestDOM.empty?(document, ~s(#{control}[checked]))
  end

  test "renders the sublabel inside the label" do
    document = render(&TestComponent.with_sublabel/1)

    assert TestDOM.text(document, ~s([data-part="sublabel"])) == "Recommended"
    assert TestDOM.text(document, ~s([data-part="label"])) =~ "Recommended"
  end

  test "disabled and required are reflected on the root and control" do
    document = render(&TestComponent.disabled/1)
    root = ~s([data-element="checkbox"])
    control = ~s([data-part="control"])

    assert TestDOM.attr(document, root, "data-disabled") == ""
    assert TestDOM.attr(document, root, "data-required") == ""
    assert TestDOM.attr(document, control, "disabled") == ""
    assert TestDOM.attr(document, control, "required") == ""
  end

  test "errors and description are linked to the control" do
    document = render(&TestComponent.with_errors/1)
    root = ~s([data-element="checkbox"])
    control = ~s([data-part="control"])

    assert TestDOM.attr(document, root, "data-invalid") == ""
    assert TestDOM.attr(document, control, "aria-invalid") == "true"

    assert TestDOM.attr(document, control, "aria-describedby") ==
             "terms-description terms-error-1"

    assert TestDOM.count(document, ~s([data-part="error"])) == 1
    assert TestDOM.text(document, ~s([data-part="error"])) =~ "must be accepted"
  end
end
