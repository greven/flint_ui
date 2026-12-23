defmodule FlintUI.Base.DatePickerTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" />
      """
    end

    def with_value(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" value={~D[2026-12-06]} />
      """
    end

    def range(assigns) do
      ~H"""
      <.date_picker
        id="stay"
        name="from"
        end_name="to"
        selection="range"
        label="Stay"
        value={{~D[2026-12-01], ~D[2026-12-05]}}
      />
      """
    end

    def formatted(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" weekday_format="narrow" />
      """
    end

    def multiple(assigns) do
      ~H"""
      <.date_picker
        id="dates"
        name="dates"
        selection="multiple"
        label="Dates"
        value={[~D[2026-12-01], ~D[2026-12-05]]}
      />
      """
    end

    def clearable(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" value={~D[2026-12-06]} clearable />
      """
    end

    def typeable(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" value={~D[2026-12-06]} typeable />
      """
    end

    def indicator_right(assigns) do
      ~H"""
      <.date_picker
        id="due"
        name="due_on"
        label="Due date"
        value={~D[2026-12-06]}
        indicator_position="right"
        clearable
      />
      """
    end

    def presets(assigns) do
      ~H"""
      <.date_picker
        id="due"
        name="due_on"
        label="Due date"
        presets={[{"Today", ~D[2026-12-06]}]}
      />
      """
    end

    def bounds(assigns) do
      ~H"""
      <.date_picker
        id="due"
        name="due_on"
        label="Due date"
        min={~D[2026-01-01]}
        max={~D[2026-12-31]}
        today={~D[2026-06-15]}
        month={~D[2026-06-01]}
        week_start={1}
        locale="de-DE"
        disabled_dates={[:weekends]}
        week_numbers
        hide_outside_days
        number_of_months={2}
      />
      """
    end

    def disabled(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" disabled />
      """
    end

    def readonly(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" value={~D[2026-12-06]} readonly />
      """
    end

    def required(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" required />
      """
    end

    def with_errors(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" errors={["is invalid"]} />
      """
    end

    def described(assigns) do
      ~H"""
      <.date_picker
        id="due"
        name="due_on"
        label="Due date"
        sublabel="Optional"
        hint="ISO format"
        description="When the invoice is due."
        help="Used for reminders."
      />
      """
    end

    def slots(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date">
        <:inner_prefix class="affix"><span data-test="ip">P</span></:inner_prefix>
        <:inner_suffix class="affix"><span data-test="is">S</span></:inner_suffix>
        <:outer_prefix class="affix"><span data-test="op">O</span></:outer_prefix>
        <:outer_suffix class="affix"><span data-test="os">U</span></:outer_suffix>
        <:header><span data-test="header">H</span></:header>
        <:footer><span data-test="footer">F</span></:footer>
      </.date_picker>
      """
    end

    def on_change(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" form="invoice-form" on_change="save" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the root with the date_picker identity and hook" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="date_picker"])

    assert TestDOM.attr(document, root, "id") == "due"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.DatePicker"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-selection") == "single"
    assert TestDOM.attr(document, root, "data-state") == "closed"
  end

  test "shows the placeholder and an empty hidden input without a value" do
    document = render(&TestComponent.default/1)

    assert TestDOM.text(document, ~s([data-part="value"])) == "Select a date"
    assert TestDOM.attr(document, ~s([data-part="value"]), "data-placeholder") == ""
    assert TestDOM.attr(document, ~s(input[type="hidden"][data-part="input"]), "value") == ""
    assert TestDOM.attr(document, ~s([data-element="date_picker"]), "data-filled") == nil
  end

  test "renders a selected value with a filled hidden input" do
    document = render(&TestComponent.with_value/1)

    assert TestDOM.text(document, ~s([data-part="value"])) == "Dec 6, 2026"
    assert TestDOM.attr(document, ~s([data-element="date_picker"]), "data-filled") == ""

    assert TestDOM.attr(document, ~s(input[type="hidden"][data-part="input"]), "name") ==
             "due_on"

    assert TestDOM.attr(document, ~s(input[type="hidden"][data-part="input"]), "value") ==
             "2026-12-06"
  end

  test "wires the trigger with ARIA attributes" do
    document = render(&TestComponent.default/1)
    trigger = ~s([data-part="trigger"])

    assert TestDOM.attr(document, trigger, "type") == "button"
    assert TestDOM.attr(document, trigger, "aria-haspopup") == "dialog"
    assert TestDOM.attr(document, trigger, "aria-expanded") == "false"
    assert TestDOM.attr(document, trigger, "aria-controls") == "due-content"
  end

  test "renders range endpoints as two hidden inputs" do
    document = render(&TestComponent.range/1)

    inputs = TestDOM.query(document, ~s(input[type="hidden"][data-part="input"]))
    assert Enum.map(inputs, &LazyHTML.attribute(&1, "data-role")) == [["start"], ["end"]]
    assert Enum.map(inputs, &LazyHTML.attribute(&1, "name")) == [["from"], ["to"]]

    assert Enum.map(inputs, &LazyHTML.attribute(&1, "value")) == [
             ["2026-12-01"],
             ["2026-12-05"]
           ]

    assert TestDOM.text(document, ~s([data-part="value"])) == "Dec 1, 2026 – Dec 5, 2026"
  end

  test "forwards the weekday format to the popup calendar" do
    assert TestDOM.attr(
             render(&TestComponent.default/1),
             ~s([data-element="date_picker"]),
             "data-weekday-format"
           ) ==
             "two_letter"

    assert TestDOM.attr(
             render(&TestComponent.formatted/1),
             ~s([data-element="date_picker"]),
             "data-weekday-format"
           ) ==
             "narrow"
  end

  test "every rendered part attribute is declared in the schema" do
    # Hidden-input attributes that mirror public props, and the root's
    # `class` prop (empty when unset).
    base = ~w(type name value form disabled class)

    scenarios = [
      {&TestComponent.default/1, base},
      {&TestComponent.with_value/1, base},
      {&TestComponent.range/1, base},
      {&TestComponent.formatted/1, base},
      {&TestComponent.multiple/1, base},
      {&TestComponent.clearable/1, base},
      {&TestComponent.indicator_right/1, base},
      {&TestComponent.presets/1, base},
      {&TestComponent.bounds/1, base},
      {&TestComponent.disabled/1, base},
      {&TestComponent.readonly/1, base},
      {&TestComponent.required/1, base},
      {&TestComponent.with_errors/1, base},
      {&TestComponent.described/1, base},
      {&TestComponent.slots/1, base},
      {&TestComponent.on_change/1, base},
      {&TestComponent.typeable/1, base ++ ~w(placeholder inputmode autocomplete spellcheck)}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.DatePicker, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    date_picker = FlintUI.Base.DatePicker

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(date_picker, default, "closed")
    PartsContract.assert_state(date_picker, default, "open", false)

    for name <- ~w(filled invalid disabled readonly) do
      PartsContract.assert_state(date_picker, default, name, false)
    end

    filled = render(&TestComponent.with_value/1)
    PartsContract.assert_state(date_picker, filled, "filled")

    invalid = render(&TestComponent.with_errors/1)
    PartsContract.assert_state(date_picker, invalid, "invalid")

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(date_picker, disabled, "disabled")

    readonly = render(&TestComponent.readonly/1)
    PartsContract.assert_state(date_picker, readonly, "readonly")
  end
end
