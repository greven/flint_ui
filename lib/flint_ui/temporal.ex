defmodule FlintUI.Temporal do
  @moduledoc false

  @type value :: Date.t() | NaiveDateTime.t() | DateTime.t()

  @type parsed :: %{
          value: value(),
          date: Date.t(),
          iso: String.t()
        }

  @doc false
  def parse!(value, attr \\ :value)

  def parse!(%DateTime{} = value, _attr) do
    %{
      value: value,
      date: DateTime.to_date(value),
      iso: DateTime.to_iso8601(value)
    }
  end

  def parse!(%NaiveDateTime{} = value, _attr) do
    %{
      value: value,
      date: NaiveDateTime.to_date(value),
      iso: NaiveDateTime.to_iso8601(value)
    }
  end

  def parse!(%Date{} = value, _attr) do
    %{value: value, date: value, iso: Date.to_iso8601(value)}
  end

  def parse!(value, attr) when is_binary(value) do
    value = String.trim(value)

    with {:error, _} <- DateTime.from_iso8601(value),
         {:error, _} <- NaiveDateTime.from_iso8601(value),
         {:error, _} <- Date.from_iso8601(value) do
      raise ArgumentError, invalid_message(attr, value)
    else
      {:ok, %DateTime{} = datetime, offset} ->
        %{
          value: datetime,
          date: datetime |> DateTime.add(offset, :second) |> DateTime.to_date(),
          iso: value
        }

      {:ok, %NaiveDateTime{} = naive} ->
        %{
          value: naive,
          date: NaiveDateTime.to_date(naive),
          iso: value
        }

      {:ok, %Date{} = date} ->
        %{value: date, date: date, iso: value}
    end
  end

  def parse!(value, attr), do: raise(ArgumentError, invalid_message(attr, value))

  @doc false
  def to_datetime!(value, attr \\ :value) do
    case parse!(value, attr) do
      %{value: %DateTime{} = datetime} -> datetime
      %{value: %NaiveDateTime{} = naive} -> DateTime.from_naive!(naive, "Etc/UTC")
      %{value: %Date{} = date} -> DateTime.new!(date, ~T[00:00:00], "Etc/UTC")
    end
  end

  defp invalid_message(attr, value) do
    "expected #{inspect(attr)} to be a DateTime, NaiveDateTime, Date, or ISO 8601 string, " <>
      "got: #{inspect(value)}"
  end
end
