defmodule FlintUI.Calendar.Values do
  @moduledoc false

  # Shared normalization for the calendar and date picker. Values are dates, not
  # instants: only the date part a value already carries is kept.

  alias FlintUI.Temporal

  @selections ~w(single multiple range)
  @formats ~w(short medium long full)
  @weekday_formats ~w(short narrow two_letter long)

  def selections, do: @selections

  def formats, do: @formats

  def weekday_formats, do: @weekday_formats

  def selection!(value) do
    if value in @selections do
      value
    else
      raise ArgumentError,
            "expected :selection to be one of #{inspect(@selections)}, got: #{inspect(value)}"
    end
  end

  def format!(value) do
    if value in @formats do
      value
    else
      raise ArgumentError,
            "expected :format to be one of #{inspect(@formats)}, got: #{inspect(value)}"
    end
  end

  @doc "Normalizes one date value to a `Date`, or `nil`."
  def date(nil, _attr), do: nil

  def date(value, attr) do
    %{date: date} = Temporal.parse!(value, attr)
    date
  end

  @doc "Normalizes one date value to an ISO 8601 date string, or `nil`."
  def iso(nil, _attr), do: nil

  def iso(value, attr) do
    value
    |> date(attr)
    |> Date.to_iso8601()
  end

  @doc "Normalizes a single value to a list with zero or one ISO date."
  def single_values(nil, _attr), do: []

  def single_values(value, attr) do
    case iso(value, attr) do
      nil -> []
      iso -> [iso]
    end
  end

  @doc "Normalizes a multiple value to a list of unique ISO dates."
  def multiple_values(nil, _attr), do: []

  def multiple_values(values, attr) when is_list(values) do
    values
    |> Enum.map(&iso(&1, attr))
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
  end

  def multiple_values(value, attr) do
    raise ArgumentError,
          "expected #{inspect(attr)} to be a list of dates when `selection=\"multiple\"`, " <>
            "got: #{inspect(value)}"
  end

  @doc "Normalizes a range value to zero or two ISO dates."
  def range_values(nil, _attr), do: []

  def range_values({start, finish}, attr) do
    start = iso(start, attr)
    finish = iso(finish, attr)

    cond do
      is_nil(start) and is_nil(finish) -> []
      is_nil(start) or is_nil(finish) -> [start || finish]
      start <= finish -> [start, finish]
      true -> [finish, start]
    end
  end

  def range_values(value, attr) do
    raise ArgumentError,
          "expected #{inspect(attr)} to be a `{start, end}` tuple when `selection=\"range\"`, " <>
            "got: #{inspect(value)}"
  end

  @doc "Normalizes `value` for the given selection to a list of ISO dates."
  def values(nil, _selection, _attr), do: []

  def values(value, "single", attr), do: single_values(value, attr)
  def values(value, "multiple", attr), do: multiple_values(value, attr)
  def values(value, "range", attr), do: range_values(value, attr)

  @doc "Normalizes the displayed month to the first day of that month."
  def month(nil, _attr), do: nil

  def month(value, attr) do
    date = date(value, attr)
    %{date | day: 1}
  end

  @doc "Validates `weekday_format` against the supported header formats."
  def weekday_format!(value) do
    if value in @weekday_formats do
      value
    else
      raise ArgumentError,
            "expected :weekday_format to be one of #{inspect(@weekday_formats)}, " <>
              "got: #{inspect(value)}"
    end
  end

  @doc "Validates and normalizes `week_start` to 1..7 (Monday..Sunday)."
  def week_start(nil), do: nil

  def week_start(value) when is_integer(value) and value in 1..7, do: value

  def week_start(value) do
    raise ArgumentError,
          "expected :week_start to be an integer from 1 (Monday) to 7 (Sunday), " <>
            "got: #{inspect(value)}"
  end

  @doc "Serializes disabled-date patterns for the client."
  def disabled_dates(nil), do: []

  def disabled_dates(patterns) when is_list(patterns) do
    Enum.map(patterns, &disabled_pattern!/1)
  end

  def disabled_dates(value) do
    raise ArgumentError, "expected :disabled_dates to be a list, got: #{inspect(value)}"
  end

  defp disabled_pattern!(%Date{} = date),
    do: %{"type" => "date", "value" => Date.to_iso8601(date)}

  defp disabled_pattern!(%Date.Range{first: first, last: last, step: step})
       when step in [1, -1] do
    %{"type" => "range", "start" => Date.to_iso8601(first), "end" => Date.to_iso8601(last)}
  end

  defp disabled_pattern!(value) when is_binary(value) do
    case Date.from_iso8601(String.trim(value)) do
      {:ok, date} ->
        disabled_pattern!(date)

      _ ->
        raise ArgumentError,
              "expected :disabled_dates date to be ISO 8601, got: #{inspect(value)}"
    end
  end

  defp disabled_pattern!(:weekends), do: %{"type" => "weekends"}
  defp disabled_pattern!(:weekdays), do: %{"type" => "weekdays"}

  defp disabled_pattern!({:weekday, day}) when day in 1..7 do
    %{"type" => "weekday", "day" => day}
  end

  defp disabled_pattern!({:month_day, month, day})
       when month in 1..12 and day in 1..31 do
    %{"type" => "month_day", "month" => month, "day" => day}
  end

  defp disabled_pattern!(value) do
    raise ArgumentError,
          "expected :disabled_dates pattern to be a Date, a Date.Range, an ISO 8601 date, " <>
            "`:weekends`, `:weekdays`, `{:weekday, 1..7}`, or `{:month_day, 1..12, 1..31}`, " <>
            "got: #{inspect(value)}"
  end

  @doc "Formats a date for the trigger label."
  def format_date(nil, _format, _locale), do: nil

  def format_date(value, format, locale) do
    date = date(value, :value)
    format = format_atom(format)
    FlintUI.Format.date(date, format: format, locale: locale)
  end

  defp format_atom("short"), do: :short
  defp format_atom("medium"), do: :medium
  defp format_atom("long"), do: :long
  defp format_atom("full"), do: :full
  defp format_atom(value) when is_atom(value), do: value
end
