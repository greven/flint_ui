defmodule FlintUI.Base.CalendarTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.PartsContract

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.calendar id="availability" />
      """
    end

    def formatted(assigns) do
      ~H"""
      <.calendar id="availability" weekday_format="two_letter" />
      """
    end

    def single_value(assigns) do
      ~H"""
      <.calendar id="availability" value={~D[2026-12-06]} />
      """
    end

    def range(assigns) do
      ~H"""
      <.calendar
        id="availability"
        selection="range"
        value={{~D[2026-12-01], ~D[2026-12-10]}}
      />
      """
    end

    def multiple(assigns) do
      ~H"""
      <.calendar
        id="availability"
        selection="multiple"
        value={[~D[2026-12-01], ~D[2026-12-15]]}
      />
      """
    end

    def bounded(assigns) do
      ~H"""
      <.calendar
        id="availability"
        min={~D[2026-01-01]}
        max={~D[2026-12-31]}
        disabled_dates={[:weekends, ~D[2026-12-25]]}
      />
      """
    end

    def localized(assigns) do
      ~H"""
      <.calendar id="availability" locale="en-GB" week_start={1} weekday_format="short" />
      """
    end

    def today(assigns) do
      ~H"""
      <.calendar id="availability" today={~D[2026-12-06]} />
      """
    end

    def month_view(assigns) do
      ~H"""
      <.calendar id="availability" default_view="month" month={~D[2026-12-01]} />
      """
    end

    def year_view(assigns) do
      ~H"""
      <.calendar id="availability" default_view="year" />
      """
    end

    def flags(assigns) do
      ~H"""
      <.calendar
        id="availability"
        hide_outside_days
        week_numbers
        bordered
        number_of_months={2}
      />
      """
    end

    def on_change(assigns) do
      ~H"""
      <.calendar id="availability" on_change="availability_changed" />
      """
    end

    def day_slot(assigns) do
      ~H"""
      <.calendar id="availability" value={~D[2026-12-06]}>
        <:day date={~D[2026-12-06]}><span data-test="busy">6</span></:day>
      </.calendar>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp attr(document, name) do
    document
    |> LazyHTML.query(~s([data-element="calendar"]))
    |> LazyHTML.attribute(name)
  end

  test "forwards the weekday format to the calendar hook" do
    assert attr(render(&TestComponent.default/1), "data-weekday-format") == ["two_letter"]
    assert attr(render(&TestComponent.formatted/1), "data-weekday-format") == ["two_letter"]
  end

  test "declares the weekday format hook in the root parts" do
    parts = FlintUI.Base.Calendar.parts_attrs()

    assert %FlintUI.Meta.PartAttr{value: "short | narrow | two_letter | long"} =
             Enum.find(parts[:root], &(&1.name == "[data-weekday-format]"))
  end

  test "every rendered part attribute is declared in the schema" do
    # `class` mirrors the public prop; HEEx renders it even when empty.
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.formatted/1, ["class"]},
      {&TestComponent.single_value/1, ["class"]},
      {&TestComponent.range/1, ["class"]},
      {&TestComponent.multiple/1, ["class"]},
      {&TestComponent.bounded/1, ["class"]},
      {&TestComponent.localized/1, ["class"]},
      {&TestComponent.today/1, ["class"]},
      {&TestComponent.month_view/1, ["class"]},
      {&TestComponent.year_view/1, ["class"]},
      {&TestComponent.flags/1, ["class"]},
      {&TestComponent.on_change/1, ["class"]},
      {&TestComponent.day_slot/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Calendar, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    calendar = FlintUI.Base.Calendar

    # The day, month, and year grids are rendered by the client hook, so no
    # server-rendered scenario matches the day-level state selectors.
    for fun <- [
          &TestComponent.default/1,
          &TestComponent.single_value/1,
          &TestComponent.today/1,
          &TestComponent.bounded/1
        ] do
      document = render(fun)

      for name <- ~w(selected today disabled) do
        PartsContract.assert_state(calendar, document, name, false)
      end
    end
  end
end
