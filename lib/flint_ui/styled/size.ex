defmodule FlintUI.Styled.Size do
  @moduledoc """
  Size helpers for generated wrappers.

  This is **generated-code API**: the styled wrappers emitted by `mix flint.add`
  call these functions at runtime, so an already generated wrapper depends on
  their names and signatures. Treat them as public and add rather than rename
  or change arity; doing so requires bumping `FlintUI.Generator.wrapper_api/0`
  so `mix flint.update` can refresh existing wrappers.

  The implementation, including how a numeric size becomes a `rem` value, is
  not frozen.
  """

  @scale ~w(xs sm md lg xl)
  @rail_tokens ~w(sm md lg)
  @rail_values %{"sm" => "12rem", "md" => "16rem", "lg" => "20rem"}
  @breakpoints ~w(sm md lg xl 2xl)

  @doc """
  Returns the scale value for one of `xs`..`xl`, or `nil` for a custom size.
  """
  def scale(size) when size in @scale, do: size
  def scale(_size), do: nil

  @doc """
  Returns a CSS declaration for a numeric pixel size, or `nil`.

  Numbers and numeric strings are divided by 16; `40` and `"40"` both become
  `2.5rem`. Other strings are left to `style` or `class`.
  """
  def style(size, property) when is_number(size), do: declaration(property, size)

  def style(size, property) when is_binary(size) do
    case Float.parse(size) do
      {number, ""} -> declaration(property, number)
      _ -> nil
    end
  end

  def style(_size, _property), do: nil

  @doc """
  Resolves a shell rail size into its preset `data-*` value and inline CSS.

  A preset (`sm`, `md`, `lg`) resolves to the preset name for a `data-*` hook.
  A number is converted from pixels to rem and any other string is used as a CSS
  length. A map or keyword list adds `--<property>-<breakpoint>` overrides for
  `sm` through `2xl`.
  """
  def resolve_rail(size, property) when is_map(size),
    do: resolve_rail_pairs(Map.to_list(size), property)

  def resolve_rail(size, property) when is_list(size) do
    if pairs?(size), do: resolve_rail_pairs(size, property), else: rail_scalar(size, property)
  end

  def resolve_rail(size, property), do: rail_scalar(size, property)

  defp resolve_rail_pairs(pairs, property) do
    pairs = Map.new(pairs, fn {key, value} -> {to_string(key), value} end)
    validate_rail_keys!(Map.keys(pairs))

    {data_size, base_style} =
      case Map.fetch(pairs, "base") do
        {:ok, value} -> rail_styled_base(value, property)
        :error -> {nil, nil}
      end

    overrides =
      Enum.flat_map(@breakpoints, fn breakpoint ->
        case Map.fetch(pairs, breakpoint) do
          {:ok, value} ->
            case rail_css_value(value) do
              nil -> []
              css -> ["#{property}-#{breakpoint}: #{css}"]
            end

          :error ->
            []
        end
      end)

    {data_size, join([base_style | overrides])}
  end

  defp rail_scalar(size, property) do
    rail_styled_base(size, property)
  end

  defp rail_styled_base(value, property) do
    case rail_base(value) do
      {nil, nil} -> {nil, nil}
      {preset, nil} -> {preset, nil}
      {nil, css} -> {nil, "#{property}: #{css}"}
    end
  end

  defp rail_base(value) do
    if rail_preset?(value) do
      {rail_preset_name(value), nil}
    else
      case rail_css_value(value) do
        nil -> {nil, nil}
        css -> {nil, css}
      end
    end
  end

  defp rail_css_value(nil), do: nil

  defp rail_css_value(value) when is_number(value), do: rem_length(value)

  defp rail_css_value(value) when is_atom(value) do
    rail_css_value(Atom.to_string(value))
  end

  defp rail_css_value(value) when is_binary(value) do
    value = String.trim(value)

    cond do
      value == "" -> nil
      Map.has_key?(@rail_values, value) -> Map.fetch!(@rail_values, value)
      true -> numeric_or_css(value)
    end
  end

  defp rail_css_value(value), do: raise(ArgumentError, invalid_rail_message(value))

  defp rail_preset?(value) when is_atom(value), do: Atom.to_string(value) in @rail_tokens
  defp rail_preset?(value) when is_binary(value), do: String.trim(value) in @rail_tokens
  defp rail_preset?(_value), do: false

  defp rail_preset_name(value) when is_atom(value), do: Atom.to_string(value)
  defp rail_preset_name(value) when is_binary(value), do: String.trim(value)

  defp numeric_or_css(value) do
    case Float.parse(value) do
      {number, ""} -> rem_length(number)
      _ -> value
    end
  end

  defp rem_length(number) when is_number(number) do
    value = number / 16

    value =
      if value == trunc(value) do
        Integer.to_string(trunc(value))
      else
        Float.to_string(value)
      end

    "#{value}rem"
  end

  defp pairs?([]), do: true

  defp pairs?(list) do
    Enum.all?(list, fn
      {key, _value} when is_atom(key) or is_binary(key) -> true
      _ -> false
    end)
  end

  defp validate_rail_keys!(keys) do
    unknown = keys -- ["base" | @breakpoints]

    if unknown != [] do
      raise ArgumentError,
            "unknown shell size breakpoint(s) #{inspect(unknown)}; " <>
              "expected base, sm, md, lg, xl, or 2xl"
    end
  end

  defp join(declarations) do
    case Enum.reject(declarations, &is_nil/1) do
      [] -> nil
      declarations -> Enum.join(declarations, "; ")
    end
  end

  defp invalid_rail_message(value) do
    "invalid shell rail size #{inspect(value)}; expected sm, md, lg, a number, " <>
      "an arbitrary CSS length, or a breakpoint map"
  end

  @doc """
  Adds a generated declaration to a global attribute map.

  The caller's `style` is kept after the generated declaration, so an explicit
  style still wins over the size input.
  """
  def put_style(rest, nil), do: rest

  def put_style(rest, declaration) do
    case Map.get(rest, :style) do
      nil ->
        Map.put(rest, :style, declaration)

      "" ->
        Map.put(rest, :style, declaration)

      user_style when is_list(user_style) ->
        Map.put(rest, :style, Enum.join([declaration | user_style], "; "))

      user_style ->
        Map.put(rest, :style, declaration <> "; " <> user_style)
    end
  end

  defp declaration(property, number) do
    value = number / 16

    value =
      if value == trunc(value) do
        Integer.to_string(trunc(value))
      else
        Float.to_string(value)
      end

    "#{property}: #{value}rem"
  end
end
