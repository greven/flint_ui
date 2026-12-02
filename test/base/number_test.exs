defmodule FlintUI.Base.NumberTest do
  use ExUnit.Case, async: false

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def example(assigns) do
      ~H"""
      <.number
        value={@value}
        format={@format}
        currency={@currency}
        currency_display={@currency_display}
        minimum_fraction_digits={@minimum}
        maximum_fraction_digits={@maximum}
        use_grouping={@use_grouping}
        sign_display={@sign_display}
        locale={@locale}
        animate={@animate}
        duration={@duration}
        delay={@delay}
        start_value={@start_value}
        id={@id}
        class={@class}
        data-role="test"
      />
      """
    end

    def lang_example(assigns) do
      ~H"""
      <.number value={@value} lang="pt-BR" />
      """
    end
  end

  defmodule Formatter do
    def format(opts) do
      send(self(), {:number_formatter, opts})
      "custom number"
    end

    def tagged(_opts, suffix), do: {:ok, "custom number " <> suffix}
  end

  @defaults %{
    value: 1234.5,
    format: "decimal",
    currency: nil,
    currency_display: "symbol",
    minimum: nil,
    maximum: nil,
    use_grouping: true,
    sign_display: "auto",
    locale: nil,
    animate: nil,
    duration: 800,
    delay: 0,
    start_value: 0,
    id: nil,
    class: nil
  }

  setup do
    previous = Application.get_env(:flint_ui, :number)

    on_exit(fn ->
      case previous do
        nil -> Application.delete_env(:flint_ui, :number)
        value -> Application.put_env(:flint_ui, :number, value)
      end
    end)

    :ok
  end

  defp render(overrides \\ %{}) do
    render_component(&TestComponent.example/1, Map.merge(@defaults, Map.new(overrides)))
    |> LazyHTML.from_fragment()
  end

  defp root(html), do: LazyHTML.query(html, ~s([data-element="number"]))
  defp attr(html, name), do: LazyHTML.attribute(root(html), name)
  defp text(html), do: root(html) |> LazyHTML.text() |> String.trim()
  defp value(html), do: LazyHTML.query(html, ~s([data-part="value"]))
  defp visual(html), do: LazyHTML.query(html, ~s([data-part="visual"]))
  defp visual_count(html), do: FlintUI.TestDOM.count(html, ~s([data-part="visual"]))

  test "renders a span with the formatted value and machine-readable number" do
    html = render()

    assert LazyHTML.tag(root(html)) == ["span"]
    assert attr(html, "data-element") == ["number"]
    assert attr(html, "data-part") == ["root"]
    assert attr(html, "data-value") == ["1234.5"]
    assert LazyHTML.attribute(value(html), "data-part") == ["value"]
    assert text(html) == "1,234.5"
  end

  test "groups thousands and trims trailing fraction zeros" do
    assert render(value: 1_234_567) |> text() == "1,234,567"
    assert render(value: 1234.5) |> text() == "1,234.5"
    assert render(value: 0.05) |> text() == "0.05"
    assert render(value: -1234.5) |> text() == "-1,234.5"
  end

  test "rounds to three fraction digits by default" do
    assert render(value: 1234.5678) |> text() == "1,234.568"
    assert render(value: 0.0004) |> text() == "0"
  end

  test "renders percentages from a fraction" do
    assert render(value: 0.42, format: "percent") |> text() == "42%"
    assert render(value: 1.5, format: "percent") |> text() == "150%"
    assert render(value: -0.075, format: "percent") |> text() == "-8%"
  end

  test "renders currencies with their own fraction digits" do
    assert render(value: 1234.5, format: "currency", currency: "USD") |> text() == "$1,234.50"

    assert render(value: 1234.5, format: "currency", currency: "EUR") |> text() ==
             "€1,234.50"

    assert render(value: 1234.5, format: "currency", currency: "JPY") |> text() == "¥1,235"

    assert render(value: -1234.5, format: "currency", currency: "USD") |> text() ==
             "-$1,234.50"
  end

  test "renders a currency code instead of an unknown symbol" do
    assert render(value: 10, format: "currency", currency: "XTS") |> text() == "XTS 10.00"

    assert render(value: 10, format: "currency", currency: "USD") |> attr("data-currency") == [
             "USD"
           ]
  end

  test "writes the ISO code and falls back to it for unsupported displays" do
    html = render(value: 10, format: "currency", currency: "USD", currency_display: "code")

    assert text(html) == "USD 10.00"
    assert attr(html, "data-currency-display") == ["code"]

    html =
      render(value: 10, format: "currency", currency: "USD", currency_display: "narrow_symbol")

    assert text(html) == "USD 10.00"
  end

  test "respects explicit fraction digits" do
    assert render(value: 1.2, minimum: 2, maximum: 2) |> text() == "1.20"
    assert render(value: 1.25, maximum: 1) |> text() == "1.3"
    assert render(value: 7, minimum: 2) |> text() == "7.00"
  end

  test "turns grouping off" do
    html = render(value: 1234.5, use_grouping: false)

    assert text(html) == "1234.5"
    assert attr(html, "data-use-grouping") == ["false"]
  end

  test "controls the sign" do
    assert render(value: 42, sign_display: "always") |> text() == "+42"
    assert render(value: -42, sign_display: "always") |> text() == "-42"
    assert render(value: 42, sign_display: "except_zero") |> text() == "+42"
    assert render(value: 0, sign_display: "except_zero") |> text() == "0"
    assert render(value: -42, sign_display: "never") |> text() == "42"
    assert render(value: -0.2, maximum: 0) |> text() == "0"
    assert render(value: -0.2, maximum: 0, sign_display: "except_zero") |> text() == "0"
    assert render(value: 0, sign_display: "always") |> text() == "+0"
  end

  test "accepts a numeric string and keeps its value for the hook" do
    html = render(value: "1234.5")

    assert text(html) == "1,234.5"
    assert attr(html, "data-value") == ["1234.5"]
  end

  test "renders the locale as lang and forwards global attributes" do
    html = render(locale: "de-DE", class: "text-2xl")

    assert attr(html, "lang") == ["de-DE"]
    assert attr(html, "data-locale") == ["de-DE"]
    assert attr(html, "class") == ["text-2xl"]
    assert attr(html, "data-role") == ["test"]
  end

  test "uses a lang global attribute when locale is not set" do
    html =
      render_component(&TestComponent.lang_example/1, %{value: 1})
      |> LazyHTML.from_fragment()

    assert attr(html, "lang") == ["pt-BR"]
  end

  test "adds the hook and visual part only when animating" do
    static = render()
    assert attr(static, "phx-hook") == []
    assert visual_count(static) == 0

    ticker = render(animate: "ticker", id: "revenue", start_value: 10, duration: 1200, delay: 200)

    assert attr(ticker, "phx-hook") == ["FlintUI.Number"]
    assert attr(ticker, "data-animate") == ["ticker"]
    assert attr(ticker, "data-start-value") == ["10"]
    assert attr(ticker, "data-duration") == ["1200"]
    assert attr(ticker, "data-delay") == ["200"]
    assert attr(ticker, "id") == ["revenue"]
    assert LazyHTML.attribute(visual(ticker), "aria-hidden") == ["true"]

    roll = render(animate: "roll", id: "total")
    assert attr(roll, "data-animate") == ["roll"]
  end

  test "delegates to the configured formatter" do
    Application.put_env(:flint_ui, :number, {Formatter, :format})

    html =
      render(
        value: 1234.5,
        format: "currency",
        currency: "EUR",
        minimum: 2,
        maximum: 2,
        sign_display: "always",
        locale: "de-DE"
      )

    assert text(html) == "custom number"
    assert_received {:number_formatter, opts}

    assert opts == %{
             value: 1234.5,
             format: :currency,
             currency: "EUR",
             currency_display: :symbol,
             minimum_fraction_digits: 2,
             maximum_fraction_digits: 2,
             use_grouping: true,
             sign_display: :always,
             locale: "de-DE"
           }
  end

  test "supports an MFA with extra arguments and an ok tuple" do
    Application.put_env(:flint_ui, :number, {Formatter, :tagged, ["extra"]})

    assert render() |> text() == "custom number extra"
  end

  test "supports a one-arity formatter function" do
    Application.put_env(:flint_ui, :number, fn _opts -> "function number" end)

    assert render() |> text() == "function number"
  end

  test "raises for an invalid formatter config or return" do
    Application.put_env(:flint_ui, :number, :invalid)
    assert_raise ArgumentError, ~r/expected :number/, fn -> render() end

    Application.put_env(:flint_ui, :number, fn _opts -> :invalid end)
    assert_raise ArgumentError, ~r/expected the :number formatter/, fn -> render() end
  end

  test "exposes a replay JS command" do
    assert %Phoenix.LiveView.JS{} = FlintUI.Base.Number.replay_number("revenue")
    assert %Phoenix.LiveView.JS{} = FlintUI.replay_number("revenue")
  end

  test "raises for an invalid value, currency, digits, or animation" do
    assert_raise ArgumentError, ~r/expected :value/, fn -> render(value: "not a number") end
    assert_raise ArgumentError, ~r/expected :value/, fn -> render(value: nil) end

    assert_raise ArgumentError, ~r/expected currency/, fn ->
      render(format: "currency")
    end

    assert_raise ArgumentError, ~r/expected :minimum_fraction_digits/, fn ->
      render(minimum: -1)
    end

    assert_raise ArgumentError, ~r/less than or equal/, fn ->
      render(minimum: 3, maximum: 1)
    end

    assert_raise ArgumentError, ~r/expected id/, fn ->
      render(animate: "ticker")
    end

    assert_raise ArgumentError, ~r/expected animate/, fn ->
      render(animate: "spin", id: "n")
    end
  end
end
