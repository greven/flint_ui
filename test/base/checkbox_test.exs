defmodule FlintUI.Base.CheckboxTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def checked_by_value(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="Terms" value="yes" checked_value="yes" />
      """
    end

    def required(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="Terms" required />
      """
    end

    def with_description(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="Terms" description="The small print." />
      """
    end

    def with_inner_block(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms">
        Custom <span data-test="label-content">label</span>
      </.checkbox>
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.checkbox id="terms" name="terms" label="Terms" tabindex="0" aria-label="Terms" />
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
    # The indicator wraps the focusable native input, so it must not be
    # aria-hidden; the decorative check mark inside keeps its own.
    assert TestDOM.attr(document, ~s([data-part="indicator"]), "aria-hidden") == nil
    assert TestDOM.attr(document, ~s([data-part="check"]), "aria-hidden") == "true"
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

  test "every rendered part attribute is declared in the schema" do
    # The root template always renders class={@class} (empty when not passed).
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.checked/1, ["class"]},
      {&TestComponent.checked_by_value/1, ["class"]},
      {&TestComponent.indeterminate/1, ["class"]},
      # native-control attributes that mirror public props, not schema metadata
      {&TestComponent.disabled/1, ["class", "disabled", "required"]},
      {&TestComponent.required/1, ["class", "required"]},
      {&TestComponent.with_errors/1, ["class"]},
      {&TestComponent.with_description/1, ["class"]},
      {&TestComponent.with_sublabel/1, ["class"]},
      {&TestComponent.with_inner_block/1, ["class"]},
      # caller-supplied :rest attributes pass through to the native control
      {&TestComponent.with_rest/1, ["class", "tabindex", "aria-label"]},
      {&TestComponent.no_mirror/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Checkbox, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    checkbox = FlintUI.Base.Checkbox

    default = render(&TestComponent.default/1)

    for name <- ~w(disabled invalid required indeterminate) do
      PartsContract.assert_state(checkbox, default, name, false)
    end

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(checkbox, disabled, "disabled")
    PartsContract.assert_state(checkbox, disabled, "required")
    PartsContract.assert_state(checkbox, disabled, "invalid", false)
    PartsContract.assert_state(checkbox, disabled, "indeterminate", false)

    required = render(&TestComponent.required/1)
    PartsContract.assert_state(checkbox, required, "required")
    PartsContract.assert_state(checkbox, required, "disabled", false)
    PartsContract.assert_state(checkbox, required, "invalid", false)

    invalid = render(&TestComponent.with_errors/1)
    PartsContract.assert_state(checkbox, invalid, "invalid")
    PartsContract.assert_state(checkbox, invalid, "disabled", false)
    PartsContract.assert_state(checkbox, invalid, "required", false)
    PartsContract.assert_state(checkbox, invalid, "indeterminate", false)

    indeterminate = render(&TestComponent.indeterminate/1)
    PartsContract.assert_state(checkbox, indeterminate, "indeterminate")
    PartsContract.assert_state(checkbox, indeterminate, "disabled", false)
    PartsContract.assert_state(checkbox, indeterminate, "invalid", false)
    PartsContract.assert_state(checkbox, indeterminate, "required", false)

    checked = render(&TestComponent.checked/1)

    for name <- ~w(disabled invalid required indeterminate) do
      PartsContract.assert_state(checkbox, checked, name, false)
    end
  end
end
