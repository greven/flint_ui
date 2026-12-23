defmodule FlintUI.Base.NumberTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def with_sign(assigns) do
      ~H"""
      <.number value={-1234.5} sign_display="always" />
      """
    end

    def with_digits(assigns) do
      ~H"""
      <.number value={1234.5} minimum_fraction_digits={2} maximum_fraction_digits={4} />
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.number value={1234.5} data-testid="num" />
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

  test "every rendered part attribute is declared in the schema" do
    # The root renders the caller's `class` prop (empty when unset).
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.currency/1, ["class"]},
      {&TestComponent.percent/1, ["class"]},
      {&TestComponent.no_grouping/1, ["class"]},
      {&TestComponent.with_locale/1, ["class"]},
      {&TestComponent.animated/1, ["class"]},
      {&TestComponent.with_sign/1, ["class"]},
      {&TestComponent.with_digits/1, ["class"]},
      {&TestComponent.with_rest/1, ["class", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Number, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    number = FlintUI.Base.Number

    # Both states are managed by the hook, so the server never renders them.
    for fun <- [&TestComponent.default/1, &TestComponent.animated/1] do
      document = render(fun)
      PartsContract.assert_state(number, document, "animated", false)
      PartsContract.assert_state(number, document, "animating", false)
    end
  end
end
