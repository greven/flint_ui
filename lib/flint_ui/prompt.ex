defmodule FlintUI.Prompt do
  @moduledoc """
  Line-based prompts for interactive Mix tasks.

  Everything goes through `Mix.shell/0`, so prompts work in any terminal Mix
  runs in and are drivable in tests with `Mix.Shell.Process`. Menus are
  numbered lists, matching the style of Igniter's own confirmations.

  Output is styled for capable terminals: ANSI colors appear when the device
  supports them (`Mix.Shell.IO` detects this; `Mix.Shell.Process` strips the
  codes in tests), and box frames appear only on a real ANSI-capable terminal.
  Everything degrades to plain text elsewhere.

  Empty input always takes the default, so a non-interactive run (piped
  stdin, CI) degrades to the defaults instead of hanging.
  """

  @doc "Prints a framed section header."
  def header(title) do
    if framed?() do
      dashes = max(34 - String.length(title) - 5, 3)

      Mix.shell().info([
        :cyan,
        :bold,
        "╭─ #{title} " <> String.duplicate("─", dashes) <> "╮",
        :reset
      ])
    else
      Mix.shell().info(title)
    end
  end

  @doc "Prints a step indicator, e.g. `Step 1 of 2`."
  def step(current, total) do
    Mix.shell().info([:dim, "Step #{current} of #{total}", :reset])
  end

  @doc "Prints a dim hint line."
  def hint(text) do
    Mix.shell().info([:dim, text, :reset])
  end

  @doc """
  Prints a summary card of the chosen options. `rows` are `{label, value}`
  pairs. Falls back to a plain list without a capable terminal.
  """
  def summary(title, rows) do
    if framed?() do
      print_box(title, rows)
    else
      Mix.shell().info("#{title}:")
      Enum.each(rows, fn {label, value} -> Mix.shell().info("  #{label}: #{value}") end)
    end
  end

  @doc """
  Asks a yes/no question, returning a boolean. Empty input takes `default`.
  """
  @spec confirm(String.t(), boolean()) :: boolean()
  def confirm(message, default \\ true) do
    suffix = if default, do: "[Y/n]", else: "[y/N]"
    answer = ask("#{message} #{suffix}") |> String.trim() |> String.downcase()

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
    print_menu(message, options, List.wrap(default))
    hint(if is_nil(default), do: "Enter a number", else: "Enter a number · empty = default")
    answer = ask("❯ ") |> String.trim()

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
  input `none` selects nothing. Default options are marked in the menu.
  """
  @spec multiselect(String.t(), [{String.t(), term()}], [term()]) :: [term()]
  def multiselect(message, options, default \\ []) do
    print_menu(message, options, default)

    hint(
      if default == [] do
        "Enter numbers, comma-separated · none = skip"
      else
        "Enter numbers, comma-separated · empty = default · none = skip"
      end
    )

    answer = ask("❯ ") |> String.trim() |> String.downcase()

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

  defp print_menu(message, options, default) do
    Mix.shell().info(message)

    options
    |> Enum.with_index(1)
    |> Enum.each(fn {{label, value}, index} ->
      if value in default do
        Mix.shell().info(["  #{index}. #{label}", :dim, " (default)", :reset])
      else
        Mix.shell().info("  #{index}. #{label}")
      end
    end)
  end

  defp print_box(title, rows) do
    contents = Enum.map(rows, fn {label, value} -> "✓ #{label}  #{value}" end)

    inner =
      Enum.max([String.length(title) + 4, 24 | Enum.map(contents, &(String.length(&1) + 2))])

    dashes = inner - String.length(title) - 3
    Mix.shell().info([:cyan, "╭─ #{title} " <> String.duplicate("─", dashes) <> "╮", :reset])

    Enum.each(contents, fn content ->
      Mix.shell().info("│ " <> pad_right(content, inner - 2) <> " │")
    end)

    Mix.shell().info([:cyan, "╰" <> String.duplicate("─", inner) <> "╯", :reset])
  end

  defp pad_right(string, width) do
    string <> String.duplicate(" ", max(width - String.length(string), 0))
  end

  defp ask(message) do
    if Mix.shell() == Mix.Shell.IO do
      Mix.shell().prompt(IO.ANSI.format([:bold, message, :reset]) |> IO.iodata_to_binary())
    else
      Mix.shell().prompt(message)
    end
  end

  defp framed?(), do: Mix.shell() == Mix.Shell.IO and IO.ANSI.enabled?()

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
