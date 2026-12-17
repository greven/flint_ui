defmodule FlintUI.Base.NumberInputTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]
  import FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.number_input name="price" value="1234.5" />
      """
    end

    def currency(assigns) do
      ~H"""
      <.number_input name="price" value="1234.5" format="currency" currency="USD" />
      """
    end

    def decimal_locale(assigns) do
      ~H"""
      <.number_input name="ratio" value="1234.5" format="decimal" locale="de-DE" />
      """
    end

    def kwd(assigns) do
      ~H"""
      <.number_input name="price" value="1" format="currency" currency="KWD" />
      """
    end

    def missing_currency(assigns) do
      ~H"""
      <.number_input name="price" value="1" format="currency" />
      """
    end

    def sub_minor_step(assigns) do
      ~H"""
      <.number_input
        name="price"
        value="1"
        format="currency"
        currency="USD"
        step="0.001"
      />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> parse()
  end

  defp control_attr(document, name) do
    attr(document, ~s([data-part="control"]), name)
  end

  test "renders the raw control without formatting by default" do
    document = render(&TestComponent.default/1)

    assert attr(document, ~s([data-element="number_input"]), "data-format") == nil
    assert control_attr(document, "name") == "price"
    assert control_attr(document, "value") == "1234.5"
    assert empty?(document, ~s([data-part="raw"]))
  end

  test "formats currency for display while keeping the visible control raw" do
    document = render(&TestComponent.currency/1)
    root = ~s([data-element="number_input"])

    assert attr(document, root, "data-format") == "currency"
    assert attr(document, root, "data-currency") == "USD"
    assert attr(document, root, "data-currency-display") == "symbol"
    assert attr(document, root, "data-step") == "0.01"

    assert control_attr(document, "name") == "price"
    assert control_attr(document, "value") == "1234.5"
    assert control_attr(document, "aria-valuetext") == "$1,234.50"

    assert attr(document, ~s([data-part="raw"]), "type") == "hidden"
    assert attr(document, ~s([data-part="raw"]), "value") == "1234.5"
    assert attr(document, ~s([data-part="raw"]), "name") == nil
  end

  test "defaults the currency step to the currency minor unit" do
    document = render(&TestComponent.kwd/1)
    assert attr(document, ~s([data-element="number_input"]), "data-step") == "0.001"
  end

  test "passes decimal formatting and locale options to the hook" do
    document = render(&TestComponent.decimal_locale/1)
    root = ~s([data-element="number_input"])

    assert attr(document, root, "data-format") == "decimal"
    assert attr(document, root, "data-currency") == nil
    assert attr(document, root, "data-locale") == "de-DE"
    assert control_attr(document, "aria-valuetext") == "1,234.5"
  end

  test "requires a currency when formatting as currency" do
    assert_raise ArgumentError, ~r/expected currency to be an ISO 4217 code/, fn ->
      render(&TestComponent.missing_currency/1)
    end
  end

  test "rejects a currency step finer than the currency minor unit" do
    assert_raise ArgumentError, ~r/expected step to have at most 2 decimal places/, fn ->
      render(&TestComponent.sub_minor_step/1)
    end
  end
end
