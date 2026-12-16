defmodule FlintUI.Base.DatePickerTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" />
      """
    end

    def formatted(assigns) do
      ~H"""
      <.date_picker id="due" name="due_on" label="Due date" weekday_format="narrow" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp attr(document, name) do
    document
    |> LazyHTML.query(~s([data-element="date_picker"]))
    |> LazyHTML.attribute(name)
  end

  test "forwards the weekday format to the popup calendar" do
    assert attr(render(&TestComponent.default/1), "data-weekday-format") == ["two_letter"]
    assert attr(render(&TestComponent.formatted/1), "data-weekday-format") == ["narrow"]
  end
end
