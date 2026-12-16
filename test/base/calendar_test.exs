defmodule FlintUI.Base.CalendarTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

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
end
