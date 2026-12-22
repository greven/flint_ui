defmodule FlintUI.Base.DatePickerTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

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
end
