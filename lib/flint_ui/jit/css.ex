defmodule FlintUI.JIT.CSS do
  @moduledoc false

  @doc """
  Parses the small, flat CSS subset FlintUI emits.

  Handles comments, comma/grouped selectors, declarations, and one level of
  `@media` blocks (including nested media inside a media query).
  """
  def parse(css) do
    css
    |> strip_comments()
    |> parse_blocks(nil, [])
    |> Enum.reverse()
  end

  def parse_declarations(block) do
    block
    |> split_declarations()
    |> Enum.flat_map(fn declaration ->
      case String.split(declaration, ":", parts: 2) do
        [property, value] ->
          property = String.trim(property)
          value = String.trim(value)
          if property == "" or value == "", do: [], else: [{property, value}]

        _ ->
          []
      end
    end)
  end

  def declarations_to_css(declarations) do
    Enum.map_join(declarations, "; ", fn {property, value} -> "#{property}: #{value}" end)
  end

  @doc "Escapes a class name for use in a CSS selector."
  def escape(class) do
    class
    |> escape_leading_digit()
    |> String.replace(":", "\\:")
    |> String.replace("=", "\\=")
    |> String.replace("/", "\\/")
    |> String.replace("!", "\\!")
  end

  defp escape_leading_digit(<<digit, rest::binary>>) when digit in ?0..?9 do
    "\\" <> Integer.to_string(digit, 16) <> " " <> rest
  end

  defp escape_leading_digit(class), do: class

  defp strip_comments(css), do: String.replace(css, ~r/\/\*.*?\*\//s, "")

  defp parse_blocks(css, media, acc) do
    css = String.trim_leading(css)

    cond do
      css == "" ->
        acc

      String.starts_with?(css, "@media") ->
        [prelude, rest] = String.split(css, "{", parts: 2)
        {block, rest} = take_block(rest)
        query = prelude |> String.trim() |> String.replace_prefix("@media", "") |> String.trim()
        acc = parse_blocks(block, combine_media(media, query), acc)
        parse_blocks(rest, media, acc)

      String.starts_with?(css, "@layer") ->
        [_prelude, rest] = String.split(css, "{", parts: 2)
        {block, rest} = take_block(rest)
        acc = parse_blocks(block, media, acc)
        parse_blocks(rest, media, acc)

      true ->
        [selector, rest] = String.split(css, "{", parts: 2)
        {block, rest} = take_block(rest)

        rule = %{
          selector: String.trim(selector),
          declarations: parse_declarations(block),
          media: media
        }

        parse_blocks(rest, media, [rule | acc])
    end
  end

  defp take_block(string), do: take_block(string, 1, [])

  defp take_block("", _depth, acc), do: {IO.iodata_to_binary(Enum.reverse(acc)), ""}

  defp take_block(<<"{", rest::binary>>, depth, acc) do
    take_block(rest, depth + 1, ["{" | acc])
  end

  defp take_block(<<"}", rest::binary>>, 1, acc) do
    {IO.iodata_to_binary(Enum.reverse(acc)), rest}
  end

  defp take_block(<<"}", rest::binary>>, depth, acc) do
    take_block(rest, depth - 1, ["}" | acc])
  end

  defp take_block(<<char::utf8, rest::binary>>, depth, acc) do
    take_block(rest, depth, [<<char::utf8>> | acc])
  end

  defp combine_media(nil, query), do: query
  defp combine_media(media, query), do: "#{media} and #{query}"

  defp split_declarations(string), do: split_declarations(string, [], [], 0, nil)

  defp split_declarations("", current, acc, _depth, _quote) do
    [current |> IO.iodata_to_binary() | acc]
    |> Enum.reverse()
  end

  defp split_declarations(<<char::utf8, rest::binary>>, current, acc, depth, quote) do
    cond do
      quote != nil and char == quote ->
        split_declarations(rest, [current, <<char::utf8>>], acc, depth, nil)

      quote != nil ->
        split_declarations(rest, [current, <<char::utf8>>], acc, depth, quote)

      char in [?', ?"] ->
        split_declarations(rest, [current, <<char::utf8>>], acc, depth, char)

      char == ?( ->
        split_declarations(rest, [current, <<char::utf8>>], acc, depth + 1, quote)

      char == ?) ->
        split_declarations(rest, [current, <<char::utf8>>], acc, max(depth - 1, 0), quote)

      char == ?; and depth == 0 ->
        split_declarations(rest, [], [IO.iodata_to_binary(current) | acc], 0, quote)

      true ->
        split_declarations(rest, [current, <<char::utf8>>], acc, depth, quote)
    end
  end
end
