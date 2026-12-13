defmodule FlintUI.Palette.Tone do
  @moduledoc """
  Derives a tone set from a palette ramp or a raw color.

  A tone set has five jobs: the fill, the label on the fill, colored text on the
  chrome or a soft fill, the tinted fill, and the tinted edge. Palette tones are
  scored against the default chrome at build time, so every shipped hue carries
  an AA label and text token. Raw colors are best-effort: the fill is used
  exactly and the label picks the stronger of white and black.
  """

  alias FlintUI.Palette

  @aa 4.5
  @aaa 7.0

  @white "oklch(100% 0 0)"
  @black "oklch(0% 0 0)"

  # The chrome ladder's mix percentages, shared by the generated CSS and the
  # contrast reference surfaces.
  @chrome %{
    page_tint: 0.0175,
    surface_light: 0.995,
    surface_dark: 0.06,
    raised_dark: 0.12,
    ink_dark: 0.9825,
    subtle: 0.03,
    strong: 0.06,
    border_subtle: 0.07,
    border: 0.12,
    border_strong: 0.18,
    neutral_soft_light: 0.06,
    neutral_soft_dark: 0.09,
    neutral_soft_border: 0.18
  }

  @doc "The AA contrast ratio threshold (normal text)."
  def aa, do: @aa

  @doc "The AAA contrast ratio threshold (normal text)."
  def aaa, do: @aaa

  @doc "Resolves a contrast target: `:aa` (default), `:aaa`, or an explicit ratio."
  def target(nil), do: @aa
  def target(:aa), do: @aa
  def target(:aaa), do: @aaa
  def target(ratio) when is_number(ratio), do: ratio * 1.0

  @doc "The chrome mix percentages used by the generated tokens."
  def chrome, do: @chrome

  @doc """
  The default light and dark backdrops a tone can sit on.

  The values are derived from the palette's `gray` ramp and the same formulas
  the chrome tokens use, so palette text and the painted surface cannot drift.
  """
  def reference_surfaces(shades) do
    base = shade_value(shades, 950)
    white = @white

    light_surface = mix(white, base, @chrome.surface_light)
    dark_surface = mix(white, base, @chrome.surface_dark)
    dark_ink = mix(white, base, @chrome.ink_dark)

    %{
      light: %{
        background: mix(base, white, @chrome.page_tint),
        surface: light_surface,
        strong: mix(base, light_surface, @chrome.strong)
      },
      dark: %{
        background: base,
        surface: dark_surface,
        strong: mix(dark_ink, dark_surface, @chrome.strong)
      }
    }
  end

  @doc """
  Derives the five palette tokens for `hue`.

  Returns a map with `:fill`, `:on`, `:text`, `:soft`, and `:soft_border`,
  written as CSS values that reference the hue's ramp.
  """
  def palette_tokens(hue, shades, opts \\ []) do
    target = target(Keyword.get(opts, :contrast))
    core = Keyword.get(opts, :core, Palette.core_shade(hue))
    core_value = shade_value(shades, core)

    surfaces =
      Keyword.get(opts, :surfaces) ||
        reference_surfaces(Palette.Tailwind.shades(:gray))

    light_soft = mix(core_value, surfaces.light.surface, 0.12)
    dark_soft = mix(core_value, surfaces.dark.surface, 0.18)

    light_step =
      text_step(shades, [surfaces.light.strong, light_soft], target, [700, 800, 900, 600])

    dark_step =
      text_step(shades, [surfaces.dark.strong, dark_soft], target, [400, 300, 200, 500])

    %{
      fill: "var(--fl-color-#{hue}-#{core})",
      on: on_value(hue, shades, core, target),
      text:
        "light-dark(\n        var(--fl-color-#{hue}-#{light_step}),\n        var(--fl-color-#{hue}-#{dark_step})\n    )",
      soft:
        "light-dark(\n        color-mix(in oklab, var(--fl-color-#{hue}) 12%, var(--fl-color-surface)),\n        color-mix(in oklab, var(--fl-color-#{hue}) 18%, var(--fl-color-surface))\n    )",
      soft_border:
        "color-mix(\n        in oklab,\n        var(--fl-color-#{hue}) var(--fl-border-strength-soft),\n        var(--fl-color-surface)\n    )"
    }
  end

  @doc """
  Derives the five raw-color inputs for a parsed color.

  The fill and text are the requested color exactly. The label picks the
  stronger of white and black; the tint uses a fixed 10% mix because a raw color
  has no ramp to tune per scheme.
  """
  def raw_tokens(source, color, opts \\ []) do
    %{
      fill: source,
      on_fill: on_fill(color, opts),
      on_text: source,
      soft: "color-mix(in oklab, #{source} 10%, var(--fl-color-surface))",
      soft_border:
        "color-mix(in oklab, #{source} var(--fl-border-strength-soft), var(--fl-color-surface))"
    }
  end

  @doc """
  The WCAG contrast ratio between two `oklch()` strings.

  Returns a float in `1.0..21.0`, or `nil` when either value cannot be parsed.
  """
  def ratio(a, b) do
    case {luminance(a), luminance(b)} do
      {ya, yb} when is_float(ya) and is_float(yb) ->
        {hi, lo} = {max(ya, yb), min(ya, yb)}
        (hi + 0.05) / (lo + 0.05)

      _ ->
        nil
    end
  end

  @doc "The WCAG relative luminance (0..1) of an `oklch()` string, or `nil`."
  def luminance(value) when is_binary(value) do
    case oklab(value) do
      {l, a, b} -> linear_luminance(oklab_to_linear(l, a, b))
      nil -> nil
    end
  end

  def luminance(_), do: nil

  @doc """
  Mixes two `oklch()` colors in oklab (`weight` of the first), returning an
  `oklch()` string. Used to model `color-mix(... N%, ...)` over a surface.
  """
  def mix(a, b, weight) when is_float(weight) do
    with {la, aa, ba} <- oklab(a),
         {lb, ab, bb} <- oklab(b) do
      l = weight * la + (1 - weight) * lb
      x = weight * aa + (1 - weight) * ab
      y = weight * ba + (1 - weight) * bb

      chroma = :math.sqrt(x * x + y * y)
      hue = :math.atan2(y, x) * 180 / :math.pi()
      hue = if hue < 0, do: hue + 360, else: hue

      "oklch(#{number(l * 100)}% #{number(chroma)} #{number(hue)})"
    end
  end

  # The label on the core fill. Prefer the ramp's near-white/near-black extremes
  # so a remapped ramp carries its label with it; fall back to pure white/black
  # when both extremes miss the target (a mid-tone fill such as red-600).
  @content_shades [50, 950]

  defp on_value(hue, shades, core, target) do
    base = shade_value(shades, core)

    {key, ratio} =
      @content_shades
      |> Enum.map(fn shade ->
        {shade, ratio(base, shade_value(shades, shade)) || 0.0}
      end)
      |> Enum.max_by(&elem(&1, 1))

    {extreme, extreme_ratio} =
      [
        {@white, ratio(base, @white) || 0.0},
        {@black, ratio(base, @black) || 0.0}
      ]
      |> prefer_white(target)

    cond do
      ratio >= target -> "var(--fl-color-#{hue}-#{key})"
      extreme_ratio >= target -> extreme
      ratio >= extreme_ratio -> "var(--fl-color-#{hue}-#{key})"
      true -> extreme
    end
  end

  # A light label is the default for a saturated fill; only switch to black
  # when white misses the target.
  defp prefer_white([{white, white_ratio}, {black, black_ratio}], target) do
    cond do
      white_ratio >= target -> {white, white_ratio}
      black_ratio >= target -> {black, black_ratio}
      white_ratio >= black_ratio -> {white, white_ratio}
      true -> {black, black_ratio}
    end
  end

  # The shade used as colored text on the chrome and soft fill. A candidate must
  # clear the target on every backdrop; fall back to the shade with the best
  # worst-case ratio when the whole ramp is too flat.
  defp text_step(shades, backgrounds, target, preferred) do
    worst_ratio = fn shade ->
      value = shade_value(shades, shade)

      backgrounds
      |> Enum.map(&(ratio(value, &1) || 0.0))
      |> Enum.min()
    end

    case Enum.find(preferred, &(worst_ratio.(&1) >= target)) do
      nil -> Enum.max_by(Palette.shade_keys(), worst_ratio)
      step -> step
    end
  end

  defp on_fill(color, opts) do
    white = ratio(color.css, @white) || 0.0
    black = ratio(color.css, @black) || 0.0

    case Keyword.get(opts, :on_fill, :best) do
      :prefer_white -> if white >= 3.0, do: @white, else: @black
      _ -> if white >= black, do: @white, else: @black
    end
  end

  defp shade_value(shades, shade), do: Map.get(shades, shade, Map.get(shades, to_string(shade)))

  # `to_string/1` switches to scientific notation for small chromas
  # (`7.65e-4`), which the oklch parser above cannot read. Keep the mixed
  # result in plain decimal form so it can be scored and used as CSS.
  defp number(value), do: :erlang.float_to_binary(value, [:compact, decimals: 6])

  defp oklab(value) when is_binary(value) do
    case Regex.run(
           ~r/^\s*oklch\(\s*([0-9.]+)(%?)\s+([0-9.]+|none)(?:\s+([0-9.]+|none))?\s*\)\s*$/,
           value
         ) do
      [_, l, percent, chroma, hue] ->
        lightness = to_float(l) |> then(&if(percent == "%", do: &1 / 100, else: &1))
        radius = to_float(chroma)
        angle = to_float(hue) * :math.pi() / 180
        {lightness, radius * :math.cos(angle), radius * :math.sin(angle)}

      _ ->
        nil
    end
  end

  defp oklab(_), do: nil

  defp linear_luminance(linear) do
    {r, g, b} = linear
    0.2126 * clamp(r) + 0.7152 * clamp(g) + 0.0722 * clamp(b)
  end

  defp oklab_to_linear(l, a, b) do
    # oklab → lms → linear sRGB (D65).
    l_ = l + 0.3963377774 * a + 0.2158037573 * b
    m_ = l - 0.1055613458 * a - 0.0638541728 * b
    s_ = l - 0.0894841775 * a - 1.2914855480 * b

    {ll, mm, ss} = {cube(l_), cube(m_), cube(s_)}

    {
      4.0767416621 * ll - 3.3077115913 * mm + 0.2309699292 * ss,
      -1.2684380046 * ll + 2.6097574011 * mm - 0.3413193965 * ss,
      -0.0041960863 * ll - 0.7034186147 * mm + 1.7076147010 * ss
    }
  end

  defp cube(x), do: x * x * x

  defp clamp(x), do: x |> max(0.0) |> min(1.0)

  defp to_float("none"), do: 0.0

  defp to_float(value) do
    # `Float.parse/1` rejects a leading dot (".194"), which minified source emits.
    value = if String.starts_with?(value, "."), do: "0" <> value, else: value

    case Float.parse(value) do
      {float, _} -> float
      :error -> 0.0
    end
  end
end
