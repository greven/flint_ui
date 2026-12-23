defmodule FlintUI.Palette.Color do
  @moduledoc """
  Parses raw colors and builds palette ramps.

  Accepted forms are `#rgb`, `#rrggbb`, `rgb(...)`, and `oklch(...)`. Alpha is
  intentionally unsupported: a translucent fill's effective color depends on the
  surface it sits on, so its labels cannot be derived up front.

  `from_color/1` turns one seed into an eleven-shade ramp, `from_stops/1`
  pins one or more stops and interpolates between them, and `transform/3`
  retunes another palette's OKLCH ramps for transform-based palettes like
  `contrast`.
  """

  @type t :: %{l: float(), c: float(), h: float(), css: String.t()}

  @black "oklch(0% 0 0)"
  @white "oklch(100% 0 0)"

  @rgb ~r/^\s*(\d{1,3})\s*(?:,\s*|\s+)(\d{1,3})\s*(?:,\s*|\s+)(\d{1,3})\s*$/

  # Ramp position of each shade key, for interpolating between stops and
  # measuring an extended shade's distance from its anchor stop.
  @positions Map.new(Enum.with_index(FlintUI.Palette.shade_keys()))

  # Tint and shade curves by index distance from the anchor stop. Distances
  # 1..6 below and 1..4 above reproduce the curves from_color/1 used with a
  # 600 anchor; larger distances extend them linearly toward the endpoints.
  @lower_lightness [0.10, 0.25, 0.45, 0.65, 0.85, 1.0]
  @lower_chroma [0.95, 0.85, 0.65, 0.45, 0.25, 0.15]
  @upper_lightness [0.15, 0.35, 0.55, 0.75]
  @upper_chroma [0.95, 0.85, 0.70, 0.55]

  @doc "The OKLCH string for black, used as a contrast endpoint."
  def black, do: @black

  @doc "The OKLCH string for white, used as a contrast endpoint."
  def white, do: @white

  @doc """
  Parses a raw color into its OKLCH components plus a canonical `oklch()` string.
  """
  @spec parse(term()) :: {:ok, t()} | :error
  def parse(value) when is_binary(value) do
    value = String.trim(value)
    lower = String.downcase(value)

    cond do
      String.starts_with?(value, "#") -> parse_hex(value)
      String.starts_with?(lower, "rgb(") -> parse_rgb(value)
      String.starts_with?(lower, "oklch(") -> parse_oklch(value)
      true -> :error
    end
  end

  def parse(_), do: :error

  defp parse_hex("#" <> hex) do
    case String.graphemes(String.downcase(hex)) do
      [r, g, b] ->
        from_hex_pairs([r <> r, g <> g, b <> b])

      [r1, r2, g1, g2, b1, b2] ->
        from_hex_pairs([r1 <> r2, g1 <> g2, b1 <> b2])

      _ ->
        :error
    end
  end

  defp from_hex_pairs(pairs) do
    case Enum.map(pairs, &hex_byte/1) do
      [{:ok, r}, {:ok, g}, {:ok, b}] -> from_srgb(r / 255, g / 255, b / 255)
      _ -> :error
    end
  end

  defp hex_byte(pair) do
    case Integer.parse(pair, 16) do
      {value, ""} when value in 0..255 -> {:ok, value}
      _ -> :error
    end
  end

  defp parse_rgb(value) do
    args = value |> String.slice(4..-1//1) |> String.trim()

    with true <- String.ends_with?(args, ")"),
         false <- String.contains?(args, "/"),
         args = args |> String.slice(0..-2//1) |> String.trim(),
         [r, g, b] <- Regex.run(@rgb, args, capture: :all_but_first),
         {r, ""} when r in 0..255 <- parse_byte(r),
         {g, ""} when g in 0..255 <- parse_byte(g),
         {b, ""} when b in 0..255 <- parse_byte(b) do
      from_srgb(r / 255, g / 255, b / 255)
    else
      _ -> :error
    end
  end

  defp parse_byte(value) do
    case Integer.parse(value) do
      {value, ""} -> {value, ""}
      _ -> :error
    end
  end

  defp parse_oklch(value) do
    args = value |> String.slice(6..-1//1) |> String.trim()

    with true <- String.ends_with?(args, ")"),
         false <- String.contains?(args, "/"),
         args = args |> String.slice(0..-2//1) |> String.replace(",", " ") |> String.split(),
         [l, c, h] <- args,
         {:ok, l} <- parse_lightness(l),
         {:ok, c} <- parse_number(c),
         true <- c >= 0,
         {:ok, h} <- parse_hue(h) do
      {:ok, %{l: l, c: c, h: h, css: oklch(l, c, h)}}
    else
      _ -> :error
    end
  end

  defp parse_lightness(value) do
    case String.ends_with?(value, "%") do
      true ->
        case parse_number(String.trim_trailing(value, "%")) do
          {:ok, l} when l >= 0 and l <= 100 -> {:ok, l / 100}
          _ -> :error
        end

      false ->
        case parse_number(value) do
          {:ok, l} when l >= 0 and l <= 1 -> {:ok, l}
          _ -> :error
        end
    end
  end

  defp parse_hue("none"), do: {:ok, 0.0}
  defp parse_hue(value), do: value |> String.trim_trailing("deg") |> parse_number()

  defp parse_number("none"), do: {:ok, 0.0}

  defp parse_number(value) do
    case Float.parse(value) do
      {number, ""} -> {:ok, number * 1.0}
      _ -> :error
    end
  end

  # sRGB → OKLab → OKLCH (D65).
  defp from_srgb(r, g, b) do
    r = linearize(r)
    g = linearize(g)
    b = linearize(b)

    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b

    l_ = cube_root(l)
    m_ = cube_root(m)
    s_ = cube_root(s)

    ok_l = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_
    ok_a = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_
    ok_b = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_

    c = :math.sqrt(ok_a * ok_a + ok_b * ok_b)
    h = :math.atan2(ok_b, ok_a) * 180 / :math.pi()
    h = if h < 0, do: h + 360, else: h

    {:ok, %{l: ok_l, c: c, h: h, css: oklch(ok_l, c, h)}}
  end

  defp linearize(value) when value <= 0.04045, do: value / 12.92
  defp linearize(value), do: :math.pow((value + 0.055) / 1.055, 2.4)

  defp cube_root(value), do: :math.pow(value, 1.0 / 3.0)

  @doc """
  Formats OKLCH components as a canonical `oklch()` string.

  `l` is a 0..1 lightness, `c` the chroma, and `h` the hue angle in degrees.
  """
  def format(l, c, h), do: oklch(l, c, h)

  defp oklch(l, c, h) do
    "oklch(#{fmt(l * 100)}% #{fmt(c)} #{fmt(h)})"
  end

  # Drop the trailing `.0` so whole numbers match the hand-written ramps
  # (`98%`, not `98.0%`) and regeneration only touches formatting when a
  # value really changed.
  defp fmt(value) do
    value
    |> Float.round(4)
    |> Float.to_string()
    |> String.replace_suffix(".0", "")
  end

  @doc """
  Builds the eleven shades from `value`, an accepted raw color string.

  The seed becomes the `600` shade exactly. Lighter and darker shades keep the
  seed's hue, interpolate toward near-white and near-black in OKLCH, and scale
  chroma down at the extremes. Raises `ArgumentError` when the color cannot be
  parsed. Equivalent to `from_stops([{600, value}])`.
  """
  def from_color(value) do
    case parse(value) do
      {:ok, _color} ->
        from_stops([{600, value}])

      :error ->
        raise ArgumentError,
              "invalid seed color #{inspect(value)}. Use #rgb, #rrggbb, rgb(...), or oklch(...)."
    end
  end

  @doc """
  Builds the eleven shades from `{shade, color}` stops.

  Each stop pins its shade to the exact color. Shades between two stops
  interpolate linearly in OKLCH along the shortest hue arc; shades beyond the
  outermost stops extend the tint and shade curves toward near-white and the
  dark asymptote, anchored at the nearest stop. A single stop at `600` is
  exactly `from_color/1`.

  Raises `ArgumentError` for an empty list, a malformed stop, an unknown or
  duplicate shade, or a color that cannot be parsed.
  """
  def from_stops(stops) when is_list(stops) do
    if stops == [],
      do: raise(ArgumentError, "from_stops/1 needs at least one {shade, color} stop")

    parsed = stops |> Enum.map(&parse_stop/1) |> Enum.sort_by(&elem(&1, 0))
    positions = Enum.map(parsed, &elem(&1, 0))

    if length(Enum.uniq(positions)) != length(positions) do
      raise ArgumentError, "from_stops/1 got duplicate stop shades"
    end

    pinned = Map.new(parsed, fn {position, color} -> {position, color.css} end)

    Map.new(@positions, fn {shade, position} ->
      {shade, shade_at(parsed, position, pinned)}
    end)
  end

  defp parse_stop({shade, value}) do
    position =
      case Map.fetch(@positions, shade) do
        {:ok, position} ->
          position

        :error ->
          raise ArgumentError,
                "unknown stop shade #{inspect(shade)}. Expected one of: #{Enum.join(FlintUI.Palette.shade_keys(), ", ")}"
      end

    case parse(value) do
      {:ok, color} ->
        {position, color}

      :error ->
        raise ArgumentError,
              "invalid stop color #{inspect(value)}. Use #rgb, #rrggbb, rgb(...), or oklch(...)."
    end
  end

  defp parse_stop(stop),
    do: raise(ArgumentError, "expected a {shade, color} stop, got: #{inspect(stop)}")

  defp shade_at(parsed, position, pinned) do
    case Map.fetch(pinned, position) do
      {:ok, css} -> css
      :error -> ramp_value(parsed, position)
    end
  end

  defp ramp_value(parsed, position) do
    prev = parsed |> Enum.take_while(fn {pos, _} -> pos < position end) |> List.last()
    next = Enum.find(parsed, fn {pos, _} -> pos > position end)

    case {prev, next} do
      {nil, {anchor_pos, anchor}} ->
        extend(anchor_pos, anchor, position, :lower)

      {{anchor_pos, anchor}, nil} ->
        extend(anchor_pos, anchor, position, :upper)

      {{prev_pos, prev}, {next_pos, next}} ->
        interpolate(prev_pos, prev, next_pos, next, position)
    end
  end

  defp interpolate(prev_pos, prev, next_pos, next, position) do
    t = (position - prev_pos) / (next_pos - prev_pos)
    l = prev.l + (next.l - prev.l) * t
    c = prev.c + (next.c - prev.c) * t
    # Shortest arc around the hue circle.
    delta = :math.fmod(next.h - prev.h + 540, 360) - 180
    h = :math.fmod(prev.h + delta * t + 360, 360)
    format(l, c, h)
  end

  defp extend(anchor_pos, anchor, position, direction) do
    distance = abs(position - anchor_pos)
    l = clamp(anchor.l, 0.30, 0.92)

    {l, chroma} =
      case direction do
        :lower ->
          factor = Enum.at(@lower_lightness, distance - 1, 1.0)
          {l + (0.985 - l) * factor, Enum.at(@lower_chroma, distance - 1, 0.15)}

        :upper ->
          factor = upper_lightness(distance)
          {l - (l - 0.27) * factor, upper_chroma(distance)}
      end

    format(l, clamp(anchor.c * chroma, 0.0, 0.4), anchor.h)
  end

  defp upper_lightness(distance) when distance <= 4, do: Enum.at(@upper_lightness, distance - 1)
  defp upper_lightness(distance), do: min(0.2 * distance - 0.05, 1.0)

  defp upper_chroma(distance) when distance <= 4, do: Enum.at(@upper_chroma, distance - 1)
  defp upper_chroma(distance), do: max(0.55 - 0.15 * (distance - 4), 0.10)

  @doc """
  Returns a shade map for `hue`, transformed from `source`.

  Options:

    * `:chroma` — multiplier for chromatic hues.
    * `:lightness` — a map of shade → OKLCH lightness for chromatic hues.
    * `:gray_chroma` — absolute chroma for the `gray` hue.
    * `:gray_hue` — hue angle for the `gray` hue.
    * `:gray_lightness` — an optional map of shade → OKLCH lightness for `gray`.
    * `:hue_shift` — degrees added to every chromatic hue.
    * `:spread` — expands each chromatic hue's lightness around its core
      shade (> 1 widens the ramp, < 1 compresses it), applied before any
      `:lightness` override.
  """
  def transform(source, hue, opts) do
    shades = source.shades(hue)
    spread = spread_core(shades, hue, opts)

    shades
    |> Enum.map(fn {shade, value} ->
      {shade, transform_shade(value, hue, shade, opts, spread)}
    end)
    |> Map.new()
  end

  # The {core lightness, factor} a :spread expands around, or nil when unused.
  defp spread_core(shades, hue, opts) do
    with true <- hue != :gray,
         factor when is_number(factor) <- Keyword.get(opts, :spread) do
      core = FlintUI.Palette.core_shade(hue)
      {:ok, %{l: l}} = parse(Map.fetch!(shades, core))
      {l, factor}
    else
      _ -> nil
    end
  end

  defp transform_shade(value, hue, shade, opts, spread) do
    {:ok, %{l: l, c: c, h: h}} = parse(value)

    {l, c, h} =
      if hue == :gray do
        {
          lightness(opts, :gray_lightness, shade, l),
          Keyword.get(opts, :gray_chroma, c),
          Keyword.get(opts, :gray_hue, h)
        }
      else
        l = spread_lightness(l, spread)

        {
          lightness(opts, :lightness, shade, l),
          min(c * Keyword.get(opts, :chroma, 1.0), 0.4),
          h + Keyword.get(opts, :hue_shift, 0)
        }
      end

    format(l, c, h)
  end

  defp spread_lightness(l, nil), do: l

  defp spread_lightness(l, {core_l, factor}) do
    clamp(core_l + (l - core_l) * factor, 0.04, 0.985)
  end

  defp lightness(opts, key, shade, default) do
    case Keyword.get(opts, key) do
      nil -> default
      map -> Map.get(map, shade, default)
    end
  end

  defp clamp(value, min, max), do: value |> max(min) |> min(max)
end
