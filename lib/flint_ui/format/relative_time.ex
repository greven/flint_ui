defmodule FlintUI.Format.RelativeTime do
  @moduledoc false

  alias FlintUI.Temporal

  defstruct [:at, :now, :format, :numeric, :locale]

  @type t :: %__MODULE__{}

  @formats [:long, :short, :narrow]
  @numerics [:auto, :always]

  @unit_labels %{
    second: "second",
    minute: "minute",
    hour: "hour",
    day: "day",
    week: "week",
    month: "month",
    year: "year"
  }

  @short_labels %{
    second: "sec.",
    minute: "min.",
    hour: "hr.",
    day: "day",
    week: "wk.",
    month: "mo.",
    year: "yr."
  }

  @narrow_labels %{
    second: "s",
    minute: "m",
    hour: "h",
    day: "d",
    week: "w",
    month: "mo",
    year: "y"
  }

  @doc false
  def resolve!(at, opts) do
    at = Temporal.to_datetime!(at, :at)

    now =
      case Keyword.get(opts, :now) do
        nil -> DateTime.utc_now()
        now -> Temporal.to_datetime!(now, :now)
      end

    %__MODULE__{
      at: at,
      now: now,
      format: enum!(Keyword.get(opts, :format, :long), :format, @formats),
      numeric: enum!(Keyword.get(opts, :numeric, :auto), :numeric, @numerics),
      locale: locale!(Keyword.get(opts, :locale))
    }
  end

  @doc false
  def format(at, opts) do
    at |> resolve!(opts) |> format_resolved!()
  end

  @doc false
  def format_resolved!(%__MODULE__{} = resolved) do
    opts = %{
      at: resolved.at,
      now: resolved.now,
      format: resolved.format,
      numeric: resolved.numeric,
      locale: resolved.locale
    }

    FlintUI.Format.Config.apply!(:relative_time, opts, fn -> builtin(resolved) end)
  end

  defp enum!(value, name, allowed) do
    if value in allowed do
      value
    else
      raise ArgumentError,
            "expected #{inspect(name)} to be one of #{inspect(Enum.sort(allowed))}, " <>
              "got: #{inspect(value)}"
    end
  end

  defp locale!(nil), do: nil

  defp locale!(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      locale -> locale
    end
  end

  defp locale!(value) do
    raise ArgumentError, "expected locale to be a string, got: #{inspect(value)}"
  end

  # Built-in English formatter

  defp builtin(%__MODULE__{at: at, now: now, format: format, numeric: numeric}) do
    at
    |> DateTime.diff(now, :second)
    |> builtin_phrase(format, numeric)
  end

  defp builtin_phrase(0, _format, _numeric), do: "now"

  defp builtin_phrase(seconds, format, numeric) do
    {unit, count} = unit_and_count(abs(seconds))

    case named_form(unit, count, seconds, numeric) do
      nil -> compose(count, unit, format, seconds)
      phrase -> phrase
    end
  end

  defp unit_and_count(seconds) when seconds < 60, do: {:second, seconds}
  defp unit_and_count(seconds) when seconds < 3_600, do: {:minute, div(seconds, 60)}
  defp unit_and_count(seconds) when seconds < 86_400, do: {:hour, div(seconds, 3_600)}

  defp unit_and_count(seconds) when seconds < 604_800, do: {:day, div(seconds, 86_400)}

  defp unit_and_count(seconds) when seconds < 2_629_800,
    do: {:week, div(seconds, 604_800)}

  defp unit_and_count(seconds) when seconds < 31_557_600,
    do: {:month, div(seconds, 2_629_800)}

  defp unit_and_count(seconds), do: {:year, div(seconds, 31_557_600)}

  defp named_form(:day, 1, seconds, :auto) when seconds < 0, do: "yesterday"
  defp named_form(:day, 1, _seconds, :auto), do: "tomorrow"
  defp named_form(:week, 1, seconds, :auto) when seconds < 0, do: "last week"
  defp named_form(:week, 1, _seconds, :auto), do: "next week"
  defp named_form(:month, 1, seconds, :auto) when seconds < 0, do: "last month"
  defp named_form(:month, 1, _seconds, :auto), do: "next month"
  defp named_form(:year, 1, seconds, :auto) when seconds < 0, do: "last year"
  defp named_form(:year, 1, _seconds, :auto), do: "next year"
  defp named_form(_unit, _count, _seconds, _numeric), do: nil

  defp compose(count, unit, :narrow, seconds) do
    label = Map.fetch!(@narrow_labels, unit)

    if seconds > 0, do: "in #{count}#{label}", else: "#{count}#{label} ago"
  end

  defp compose(count, unit, format, seconds) do
    label =
      case format do
        :long -> pluralize(Map.fetch!(@unit_labels, unit), count)
        :short -> short_label(unit, count)
      end

    if seconds > 0, do: "in #{count} #{label}", else: "#{count} #{label} ago"
  end

  # The short form abbreviates every unit except the day, which has no
  # abbreviation and keeps its plural.
  defp short_label(:day, count), do: pluralize("day", count)
  defp short_label(unit, _count), do: Map.fetch!(@short_labels, unit)

  defp pluralize(label, 1), do: label
  defp pluralize(label, _count), do: label <> "s"
end
