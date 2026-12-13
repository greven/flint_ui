defmodule FlintUI.Format.Date do
  @moduledoc false

  alias FlintUI.Temporal

  defstruct [:value, :date, :iso, :format, :locale]

  @type t :: %__MODULE__{}

  @formats [:short, :medium, :long, :full]

  @patterns %{
    short: "%-m/%-d/%y",
    medium: "%b %-d, %Y",
    long: "%B %-d, %Y",
    full: "%A, %B %-d, %Y"
  }

  @doc false
  def resolve!(value, opts) do
    parsed = Temporal.parse!(value, :value)

    %__MODULE__{
      value: parsed.value,
      date: parsed.date,
      iso: parsed.iso,
      format: enum!(Keyword.get(opts, :format, :medium), :format, @formats),
      locale: locale!(Keyword.get(opts, :locale))
    }
  end

  @doc false
  def format(value, opts) do
    value |> resolve!(opts) |> format_resolved!()
  end

  @doc false
  def format_resolved!(%__MODULE__{} = resolved) do
    opts = %{value: resolved.date, format: resolved.format, locale: resolved.locale}

    FlintUI.Format.Config.apply!(:date, opts, fn -> builtin(resolved) end)
  end

  defp builtin(%__MODULE__{date: date, format: format}) do
    Calendar.strftime(date, Map.fetch!(@patterns, format))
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
end
