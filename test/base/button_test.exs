defmodule FlintUI.Base.ButtonTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.button>Save</.button>
      """
    end

    def trigger(assigns) do
      ~H"""
      <.button trigger>Filters</.button>
      """
    end

    def custom_indicator(assigns) do
      ~H"""
      <.button trigger>
        Filters
        <:indicator><span data-test="custom-indicator">v</span></:indicator>
      </.button>
      """
    end

    def link(assigns) do
      ~H"""
      <.button trigger href="/filters">Filters</.button>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "does not render an indicator by default" do
    document = render(&TestComponent.default/1)

    assert TestDOM.empty?(document, ~s([data-part="indicator"]))
  end

  test "trigger adds the decorative default indicator" do
    document = render(&TestComponent.trigger/1)

    indicator = ~s([data-element="button"] > [data-part="indicator"])
    assert TestDOM.count(document, indicator) == 1
    assert TestDOM.attr(document, indicator, "aria-hidden") == "true"
    assert TestDOM.attr(document, indicator, "data-default") == ""
    assert TestDOM.count(document, "#{indicator} svg") == 1
  end

  test "the indicator slot replaces the default chevron" do
    document = render(&TestComponent.custom_indicator/1)

    indicator = ~s([data-element="button"] > [data-part="indicator"])
    assert TestDOM.count(document, indicator) == 1
    assert TestDOM.count(document, ~s(#{indicator} [data-test="custom-indicator"])) == 1
    assert TestDOM.empty?(document, "#{indicator}[data-default]")
    assert TestDOM.empty?(document, "#{indicator} svg")
  end

  test "links render the indicator too" do
    document = render(&TestComponent.link/1)

    assert TestDOM.count(
             document,
             ~s([data-element="button"] > [data-part="indicator"])
           ) == 1
  end
end
