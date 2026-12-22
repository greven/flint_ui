defmodule FlintUI.FormatTest do
  use ExUnit.Case, async: true

  @now ~U[2024-06-15 12:00:00Z]

  test "formats numbers with built-in options" do
    assert FlintUI.Format.number(1234.5) == "1,234.5"
    assert FlintUI.Format.number(0.42, format: :percent) == "42%"

    assert FlintUI.Format.number(1234.5, format: :currency, currency: "EUR", locale: "de-DE") ==
             "€1,234.50"
  end

  test "formats dates with built-in styles" do
    assert FlintUI.Format.date(~D[2024-06-15]) == "Jun 15, 2024"
    assert FlintUI.Format.date(~D[2024-06-15], format: :short) == "6/15/24"
    assert FlintUI.Format.date(~D[2024-06-15], format: :long) == "June 15, 2024"
  end

  test "formats relative times with built-in styles" do
    at = DateTime.add(@now, -3, :hour)

    assert FlintUI.Format.relative_time(at, now: @now) == "3 hours ago"
    assert FlintUI.Format.relative_time(at, now: @now, format: :short) == "3 hr. ago"
    assert FlintUI.Format.relative_time(at, now: @now, format: :narrow) == "3h ago"
  end

  test "raises for invalid values" do
    assert_raise ArgumentError, ~r/expected :value/, fn ->
      FlintUI.Format.number("not a number")
    end

    assert_raise ArgumentError, ~r/expected :format/, fn ->
      FlintUI.Format.date(~D[2024-06-15], format: :unknown)
    end
  end
end
