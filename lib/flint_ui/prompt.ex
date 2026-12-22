defmodule FlintUI.Prompt do
  @moduledoc """
  Line-based prompts for interactive Mix tasks.

  Everything goes through `Mix.shell/0`, so prompts work in any terminal Mix
  runs in and are drivable in tests with `Mix.Shell.Process`. Menus are
  numbered lists, matching the style of Igniter's own confirmations.

  Empty input always takes the default, so a non-interactive run (piped
  stdin, CI) degrades to the defaults instead of hanging.
  """

  @doc """
  Asks a yes/no question, returning a boolean. Empty input takes `default`.
  """
  @spec confirm(String.t(), boolean()) :: boolean()
  def confirm(message, default \\ true) do
    suffix = if default, do: "[Y/n]", else: "[y/N]"
    answer = Mix.shell().prompt("#{message} #{suffix}") |> String.trim() |> String.downcase()

    case answer do
      "" -> default
      "y" -> true
      "yes" -> true
      "n" -> false
      "no" -> false
      _ -> confirm(message, default)
    end
  end

  @doc """
  Numbered single-choice menu. `options` are `{label, value}` pairs.

  Returns the selected value. Empty input takes `default` (a value from the
  options, or `nil` to re-ask).
  """
  @spec select(String.t(), [{String.t(), term()}], term()) :: term()
  def select(message, options, default \\ nil) do
    print_menu(message, options)
    answer = Mix.shell().prompt("Input number ❯ ") |> String.trim()

    case parse_index(answer, options) do
      {:ok, value} ->
        value

      :empty when not is_nil(default) ->
        default

      _ ->
        select(message, options, default)
    end
  end

  @doc """
  Numbered multi-select menu. `options` are `{label, value}` pairs.

  Accepts comma- or space-separated numbers and returns the selected values
  in menu order. Empty input takes `default` (a list of values); the literal
  input `none` selects nothing.
  """
  @spec multiselect(String.t(), [{String.t(), term()}], [term()]) :: [term()]
  def multiselect(message, options, default \\ []) do
    print_menu(message, options)

    hint =
      if default == [] do
        "Input numbers (comma-separated, or 'none') ❯ "
      else
        "Input numbers (comma-separated, empty for default, or 'none') ❯ "
      end

    answer = Mix.shell().prompt(hint) |> String.trim() |> String.downcase()

    cond do
      answer == "" ->
        default

      answer in ["none", "0", "-"] ->
        []

      true ->
        case parse_indices(answer, options) do
          {:ok, values} -> values
          :error -> multiselect(message, options, default)
        end
    end
  end

  defp print_menu(message, options) do
    Mix.shell().info(message)

    options
    |> Enum.with_index(1)
    |> Enum.each(fn {{label, _value}, index} ->
      Mix.shell().info("  #{index}. #{label}")
    end)
  end

  defp parse_index("", _options), do: :empty

  defp parse_index(answer, options) do
    with {index, ""} <- Integer.parse(answer),
         true <- index >= 1 and index <= length(options) do
      {:ok, options |> Enum.at(index - 1) |> elem(1)}
    else
      _ -> :error
    end
  end

  defp parse_indices(answer, options) do
    parsed = answer |> String.split(~r/[\s,]+/, trim: true) |> Enum.map(&Integer.parse/1)

    with true <- Enum.all?(parsed, &match?({_, ""}, &1)),
         indices = parsed |> Enum.map(&elem(&1, 0)) |> Enum.uniq() |> Enum.sort(),
         true <- Enum.all?(indices, &(&1 >= 1 and &1 <= length(options))) do
      {:ok, Enum.map(indices, fn index -> options |> Enum.at(index - 1) |> elem(1) end)}
    else
      _ -> :error
    end
  end
end
