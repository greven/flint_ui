defmodule FlintUI.Base.NumberTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.number value={1234.5} />
      """
    end

    def currency(assigns) do
      ~H"""
      <.number value={1234.5} format="currency" currency="USD" />
      """
    end

    def percent(assigns) do
      ~H"""
      <.number value={0.42} format="percent" />
      """
    end

    def no_grouping(assigns) do
      ~H"""
      <.number value={1234.5} use_grouping={false} />
      """
    end

    def with_locale(assigns) do
      ~H"""
      <.number value={1234.5} locale="de-DE" class="text-2xl" />
      """
    end

    def animated(assigns) do
      ~H"""
      <.number value={1234.5} animate="ticker" id="revenue" start_value={10} />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a span with the formatted value and machine-readable number" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="number"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-value") == "1234.5"
    assert TestDOM.text(document, ~s([data-part="value"])) == "1,234.5"
  end

  test "renders currency with the currency symbol and fraction digits" do
    document = render(&TestComponent.currency/1)
    root = ~s([data-element="number"])

    assert TestDOM.attr(document, root, "data-format") == "currency"
    assert TestDOM.attr(document, root, "data-currency") == "USD"
    assert TestDOM.text(document, ~s([data-part="value"])) == "$1,234.50"
  end

  test "renders percentages from a fraction" do
    document = render(&TestComponent.percent/1)

    assert TestDOM.text(document, ~s([data-part="value"])) == "42%"
  end

  test "turns grouping off" do
    document = render(&TestComponent.no_grouping/1)
    root = ~s([data-element="number"])

    assert TestDOM.attr(document, root, "data-use-grouping") == "false"
    assert TestDOM.text(document, ~s([data-part="value"])) == "1234.5"
  end

  test "renders the locale as lang and forwards class" do
    document = render(&TestComponent.with_locale/1)
    root = ~s([data-element="number"])

    assert TestDOM.attr(document, root, "lang") == "de-DE"
    assert TestDOM.attr(document, root, "data-locale") == "de-DE"
    assert TestDOM.attr(document, root, "class") == "text-2xl"
  end

  test "adds the hook and visual part only when animating" do
    static = render(&TestComponent.default/1)
    assert TestDOM.attr(static, ~s([data-element="number"]), "phx-hook") == nil
    assert TestDOM.empty?(static, ~s([data-part="visual"]))

    document = render(&TestComponent.animated/1)
    root = ~s([data-element="number"])

    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Number"
    assert TestDOM.attr(document, root, "data-animate") == "ticker"
    assert TestDOM.attr(document, root, "data-start-value") == "10"
    assert TestDOM.attr(document, root, "id") == "revenue"
    assert TestDOM.attr(document, ~s([data-part="visual"]), "aria-hidden") == "true"
  end
end
