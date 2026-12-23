defmodule FlintUI.Palette.Nord do
  @moduledoc """
  The Nord palette.

  Accent hues are seeded from Nord's frost and aurora colors and expanded
  into eleven-shade ramps in OKLCH (`FlintUI.Palette.Color.from_stops/1`).
  Hues Nord does not define rotate a neighbouring accent's hue by a few
  degrees instead of inventing a color. Accents pin at both `400`
  (dark-scheme text) and `600` (the core fill).

  The `gray` ramp pins Nord's snow storm and polar night neutrals and
  interpolates the missing middle steps between them, so the chrome ladder
  paints in Nord's blue-gray rather than a generic gray.

  Colors from [Nord](https://www.nordtheme.com) (MIT).
  """

  use FlintUI.Palette

  alias FlintUI.Palette.Color

  # Nord's frost and aurora accents.
  @accents %{
    frost_teal: "#8fbcbb",
    frost_cyan: "#88c0d0",
    frost_blue: "#81a1c1",
    frost_deep: "#5e81ac",
    aurora_red: "#bf616a",
    aurora_orange: "#d08770",
    aurora_yellow: "#ebcb8b",
    aurora_green: "#a3be8c",
    aurora_purple: "#b48ead"
  }

  # Portable hue -> {accent, hue rotation in degrees}. The rotations only
  # spread hues Nord does not define; near-matching accents keep their hue.
  @mapping %{
    red: {:aurora_red, 12},
    rose: {:aurora_red, 2},
    orange: {:aurora_orange, 3},
    amber: {:aurora_orange, 20},
    yellow: {:aurora_yellow, -8},
    lime: {:aurora_green, 0},
    green: {:aurora_green, 18},
    emerald: {:aurora_green, 32},
    teal: {:frost_teal, -10},
    cyan: {:frost_cyan, 4},
    sky: {:frost_blue, -7},
    blue: {:frost_deep, 9},
    indigo: {:frost_deep, 23},
    violet: {:aurora_purple, -40},
    purple: {:aurora_purple, -30},
    fuchsia: {:aurora_purple, -10},
    pink: {:aurora_purple, 28}
  }

  # Snow storm pins the light end and polar night the dark end; the middle
  # steps Nord does not define interpolate between them.
  @gray_stops [
    {50, "#eceff4"},
    {100, "#e5e9f0"},
    {200, "#d8dee9"},
    {700, "#4c566a"},
    {800, "#434c5e"},
    {900, "#3b4252"},
    {950, "#2e3440"}
  ]

  @gray_shades Color.from_stops(@gray_stops)

  # Accents pin at 400 (dark-scheme text) and 600 (the core fill).
  @pins [400, 600]

  @accent_colors Map.new(@accents, fn {name, hex} ->
                   {:ok, color} = Color.parse(hex)
                   {name, color}
                 end)

  @impl true
  def shades(:gray), do: @gray_shades

  def shades(hue) do
    {anchor, rotation} = Map.fetch!(@mapping, hue)
    %{l: l, c: c, h: h} = Map.fetch!(@accent_colors, anchor)
    # Keep the rotated hue within 0..360 so tone scoring can parse it.
    hue = :math.fmod(h + rotation + 360, 360)
    color = Color.format(l, c, hue)
    Color.from_stops(Enum.map(@pins, &{&1, color}))
  end
end
