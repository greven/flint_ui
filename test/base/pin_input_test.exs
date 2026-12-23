defmodule FlintUI.Base.PinInputTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Verification code" />
      """
    end

    def with_value(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" value="12" />
      """
    end

    def complete(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" value="1234" />
      """
    end

    def numeric(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" type="numeric" />
      """
    end

    def masked(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" mask />
      """
    end

    def with_errors(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" errors={["is invalid"]} />
      """
    end

    def disabled(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" disabled />
      """
    end

    def readonly(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" readonly />
      """
    end

    def required(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" required />
      """
    end

    def regex(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" type="regex" pattern="[0-3]" />
      """
    end

    def with_placeholder(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" placeholder="•" />
      """
    end

    def described(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" description="The code we sent you." />
      """
    end

    def one_time_code(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" one_time_code />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  defp input_values(document) do
    document
    |> TestDOM.query(~s([data-part="input"]))
    |> LazyHTML.attribute("value")
  end

  test "renders a named group with one text input per cell" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="pin_input"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "role") == "group"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.PinInput"
    assert TestDOM.attr(document, root, "data-type") == "alphanumeric"
    assert TestDOM.attr(document, root, "data-length") == "4"

    assert TestDOM.attr(document, ~s([data-part="label"]), "id") == "otp-label"
    assert TestDOM.attr(document, root, "aria-labelledby") == "otp-label"

    assert TestDOM.count(document, ~s([data-part="input"])) == 4
    assert input_values(document) == ["", "", "", ""]
  end

  test "renders one hidden input with the joined code" do
    document = render(&TestComponent.with_value/1)
    hidden = ~s([data-part="hidden_input"])

    assert TestDOM.count(document, hidden) == 1
    assert TestDOM.attr(document, hidden, "type") == "hidden"
    assert TestDOM.attr(document, hidden, "name") == "code"
    assert TestDOM.attr(document, hidden, "value") == "12"
  end

  test "splits the value across the cells from the start" do
    document = render(&TestComponent.with_value/1)

    assert input_values(document) == ["1", "2", "", ""]
    assert TestDOM.attr(document, ~s([data-element="pin_input"]), "data-complete") == nil
  end

  test "marks a full code complete" do
    document = render(&TestComponent.complete/1)

    assert input_values(document) == ["1", "2", "3", "4"]
    assert TestDOM.attr(document, ~s([data-element="pin_input"]), "data-complete") == ""
  end

  test "numeric type uses digit labels and a numeric keyboard" do
    document = render(&TestComponent.numeric/1)
    inputs = TestDOM.query(document, ~s([data-part="input"]))

    assert LazyHTML.attribute(inputs, "inputmode") == ["numeric", "numeric", "numeric", "numeric"]

    assert LazyHTML.attribute(inputs, "aria-label") == [
             "Digit 1 of 4",
             "Digit 2 of 4",
             "Digit 3 of 4",
             "Digit 4 of 4"
           ]
  end

  test "mask renders password inputs" do
    document = render(&TestComponent.masked/1)
    inputs = TestDOM.query(document, ~s([data-part="input"]))

    assert TestDOM.attr(document, ~s([data-element="pin_input"]), "data-mask") == ""
    assert LazyHTML.attribute(inputs, "type") == ["password", "password", "password", "password"]
  end

  test "errors mark the group and cells as invalid" do
    document = render(&TestComponent.with_errors/1)
    root = ~s([data-element="pin_input"])

    assert TestDOM.attr(document, root, "data-invalid") == ""
    assert TestDOM.attr(document, root, "aria-invalid") == "true"
    assert TestDOM.count(document, ~s([data-part="error"])) == 1
  end

  test "disabled disables every cell and the hidden input" do
    document = render(&TestComponent.disabled/1)
    root = ~s([data-element="pin_input"])
    inputs = TestDOM.query(document, ~s([data-part="input"]))

    assert TestDOM.attr(document, root, "data-disabled") == ""
    assert LazyHTML.attribute(inputs, "disabled") == ["", "", "", ""]
    assert TestDOM.attr(document, ~s([data-part="hidden_input"]), "disabled") == ""
  end

  test "every rendered part attribute is declared in the schema" do
    # Static cell attributes and the root's `class` prop (empty when unset).
    cell_statics = ["spellcheck", "autocapitalize", "class"]

    scenarios = [
      {&TestComponent.default/1, cell_statics},
      {&TestComponent.with_value/1, cell_statics},
      {&TestComponent.complete/1, cell_statics},
      {&TestComponent.numeric/1, cell_statics},
      {&TestComponent.masked/1, cell_statics},
      {&TestComponent.with_errors/1, cell_statics},
      {&TestComponent.disabled/1, cell_statics},
      {&TestComponent.readonly/1, cell_statics},
      {&TestComponent.required/1, cell_statics},
      {&TestComponent.regex/1, cell_statics},
      {&TestComponent.with_placeholder/1, cell_statics},
      {&TestComponent.described/1, cell_statics},
      {&TestComponent.one_time_code/1, cell_statics}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.PinInput, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    pin_input = FlintUI.Base.PinInput

    default = render(&TestComponent.default/1)

    for name <- ~w(disabled readonly invalid required complete) do
      PartsContract.assert_state(pin_input, default, name, false)
    end

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(pin_input, disabled, "disabled")
    PartsContract.assert_state(pin_input, disabled, "readonly", false)

    readonly = render(&TestComponent.readonly/1)
    PartsContract.assert_state(pin_input, readonly, "readonly")
    PartsContract.assert_state(pin_input, readonly, "disabled", false)

    invalid = render(&TestComponent.with_errors/1)
    PartsContract.assert_state(pin_input, invalid, "invalid")

    required = render(&TestComponent.required/1)
    PartsContract.assert_state(pin_input, required, "required")

    complete = render(&TestComponent.complete/1)
    PartsContract.assert_state(pin_input, complete, "complete")
    PartsContract.assert_state(pin_input, render(&TestComponent.with_value/1), "complete", false)
  end
end
