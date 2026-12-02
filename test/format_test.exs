defmodule FlintUI.FormatTest do
  use ExUnit.Case, async: false

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule Formatter do
    def number(opts) do
      send(self(), {:formatted, :number, opts})
      "custom number"
    end

    def date(opts) do
      send(self(), {:formatted, :date, opts})
      "custom date"
    end

    def relative_time(opts) do
      send(self(), {:formatted, :relative_time, opts})
      "custom phrase"
    end

    def tagged(_opts, suffix), do: {:ok, "custom " <> suffix}
  end

  defmodule TestComponent do
    use FlintUI

    def example(assigns) do
      ~H"""
      <.number value={@value} />
      <.date value={@date} format="long" />
      <.relative_time at={@at} now={@now} format="short" />
      """
    end
  end

  @now ~U[2024-06-15 12:00:00Z]

  setup do
    keys = [:number, :date, :relative_time]
    previous = Map.new(keys, &{&1, Application.get_env(:flint_ui, &1)})

    on_exit(fn ->
      Enum.each(previous, fn
        {key, nil} -> Application.delete_env(:flint_ui, key)
        {key, value} -> Application.put_env(:flint_ui, key, value)
      end)
    end)

    :ok
  end

  test "formats numbers with the component's built-in options" do
    assert FlintUI.Format.number(1234.5) == "1,234.5"
    assert FlintUI.Format.number(1234.5678) == "1,234.568"
    assert FlintUI.Format.number(0.42, format: :percent) == "42%"

    assert FlintUI.Format.number(1234.5,
             format: :currency,
             currency: "EUR",
             locale: "de-DE"
           ) == "€1,234.50"

    assert FlintUI.Format.number(1.2, minimum_fraction_digits: 2, maximum_fraction_digits: 2) ==
             "1.20"
  end

  test "formats dates with the component's built-in styles" do
    assert FlintUI.Format.date(~D[2024-06-15]) == "Jun 15, 2024"
    assert FlintUI.Format.date(~D[2024-06-15], format: :short) == "6/15/24"
    assert FlintUI.Format.date(~D[2024-06-15], format: :long) == "June 15, 2024"
    assert FlintUI.Format.date(~D[2024-06-15], format: :full) == "Saturday, June 15, 2024"
  end

  test "uses the date written in an ISO offset" do
    assert FlintUI.Format.date("2024-06-15T00:30:00+02:00") == "Jun 15, 2024"
  end

  test "formats relative times with the component's built-in styles" do
    at = DateTime.add(@now, -3, :hour)

    assert FlintUI.Format.relative_time(at, now: @now) == "3 hours ago"
    assert FlintUI.Format.relative_time(at, now: @now, format: :short) == "3 hr. ago"
    assert FlintUI.Format.relative_time(at, now: @now, format: :narrow) == "3h ago"
    assert FlintUI.Format.relative_time(at, now: @now, numeric: :always) == "3 hours ago"
  end

  test "delegates each formatter to its configured module" do
    Application.put_env(:flint_ui, :number, {Formatter, :number})
    Application.put_env(:flint_ui, :date, {Formatter, :date})
    Application.put_env(:flint_ui, :relative_time, {Formatter, :relative_time})

    assert FlintUI.Format.number(1, format: :currency, currency: "EUR") == "custom number"
    assert FlintUI.Format.date(~D[2024-06-15], format: :long, locale: "fr") == "custom date"

    assert FlintUI.Format.relative_time(~U[2024-06-15 09:00:00Z],
             now: @now,
             format: :short,
             numeric: :always
           ) == "custom phrase"

    assert_received {:formatted, :number,
                     %{value: 1, format: :currency, currency: "EUR", locale: nil}}

    assert_received {:formatted, :date, %{value: ~D[2024-06-15], format: :long, locale: "fr"}}

    assert_received {:formatted, :relative_time,
                     %{
                       at: ~U[2024-06-15 09:00:00Z],
                       now: @now,
                       format: :short,
                       numeric: :always,
                       locale: nil
                     }}
  end

  test "supports an MFA formatter and unwraps an ok tuple" do
    Application.put_env(:flint_ui, :number, {Formatter, :tagged, ["number"]})

    assert FlintUI.Format.number(1) == "custom number"
  end

  test "component output matches the formatter" do
    html =
      render_component(&TestComponent.example/1, %{
        value: 1234.5,
        date: ~D[2024-06-15],
        at: DateTime.add(@now, -3, :hour),
        now: @now
      })
      |> LazyHTML.from_fragment()

    assert LazyHTML.query(html, ~s([data-element="number"])) |> LazyHTML.text() |> String.trim() ==
             FlintUI.Format.number(1234.5)

    assert LazyHTML.query(html, ~s([data-element="date"])) |> LazyHTML.text() |> String.trim() ==
             FlintUI.Format.date(~D[2024-06-15], format: :long)

    assert LazyHTML.query(html, ~s([data-element="relative_time"]))
           |> LazyHTML.text()
           |> String.trim() ==
             FlintUI.Format.relative_time(DateTime.add(@now, -3, :hour),
               now: @now,
               format: :short
             )
  end

  test "raises for invalid values and options" do
    assert_raise ArgumentError, ~r/expected :value/, fn ->
      FlintUI.Format.number("not a number")
    end

    assert_raise ArgumentError, ~r/expected :sign_display/, fn ->
      FlintUI.Format.number(1, format: :currency, currency: "EUR", sign_display: :wat)
    end

    assert_raise ArgumentError, ~r/expected :format/, fn ->
      FlintUI.Format.date(~D[2024-06-15], format: :unknown)
    end

    assert_raise ArgumentError, ~r/expected :value/, fn ->
      FlintUI.Format.date("not a date")
    end

    assert_raise ArgumentError, ~r/expected :format/, fn ->
      FlintUI.Format.relative_time(@now, now: @now, format: :unknown)
    end
  end
end
