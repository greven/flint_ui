defmodule FlintUI.Palette.Catppuccin do
  @moduledoc """
  The Catppuccin Mocha palette.

  Accent hues are seeded from Catppuccin Mocha's accent colors and expanded
  into eleven-shade ramps in OKLCH (`FlintUI.Palette.Color.from_stops/1`), so
  every hue keeps a full light-to-dark spectrum. Hues Catppuccin does not
  define (orange, amber, lime, emerald, cyan, sky, violet, fuchsia) rotate a
  neighbouring accent's hue by a few degrees instead of inventing a color.

  Mocha accents are light colors meant for dark backgrounds and pastel fills,
  so each pins at both `400` (where dark-scheme text resolves) and `600` (the
  core fill); the ramp extends lighter below and darker above.

  The `gray` ramp is Catppuccin's own neutral scale from `text` to `crust`, so
  the chrome ladder — surfaces, borders, and text tiers — paints in Mocha's
  base, surface, overlay, and subtext colors rather than a generic gray.

  Colors from [Catppuccin](https://github.com/catppuccin/catppuccin) (MIT).
  """

  use FlintUI.Palette

  alias FlintUI.Palette.Color

  # Catppuccin Mocha accents.
  @accents %{
    red: "#f38ba8",
    maroon: "#eba0ac",
    peach: "#fab387",
    yellow: "#f9e2af",
    green: "#a6e3a1",
    teal: "#94e2d5",
    sky: "#89dceb",
    sapphire: "#74c7ec",
    blue: "#89b4fa",
    lavender: "#b4bfe8",
    pink: "#f5c2e7",
    mauve: "#cba6f7"
  }

  # Portable hue -> {accent, hue rotation in degrees}. The rotations only
  # spread hues Catppuccin does not define, named accents keep their hue.
  @mapping %{
    red: {:red, 0},
    orange: {:peach, -12},
    amber: {:peach, 6},
    yellow: {:yellow, -11},
    lime: {:green, -11},
    green: {:green, 0},
    emerald: {:green, 20},
    teal: {:teal, 0},
    cyan: {:sky, 11},
    sky: {:sapphire, 13},
    blue: {:blue, 0},
    indigo: {:lavender, 0},
    violet: {:mauve, -12},
    purple: {:mauve, 0},
    fuchsia: {:mauve, 18},
    pink: {:pink, 0},
    rose: {:maroon, 0}
  }

  # Catppuccin Mocha neutrals, lightest first. `gray` drives the chrome
  # ladder; `mantle` sits between `base` and `crust` and is omitted.
  @gray [
    # text
    {50, "#cdd6f4"},
    # subtext 1
    {100, "#bac2de"},
    # subtext 0
    {200, "#a6adc8"},
    # overlay 2
    {300, "#9399b2"},
    # overlay 1
    {400, "#7f849c"},
    # overlay 0
    {500, "#6c7086"},
    # surface 2
    {600, "#585b70"},
    # surface 1
    {700, "#45475a"},
    # surface 0
    {800, "#313244"},
    # base
    {900, "#1e1e2e"},
    # crust
    {950, "#11111b"}
  ]

  # Mocha accents pin at 400 (dark-scheme text) and 600 (the core fill).
  @pins [400, 600]

  @accent_colors Map.new(@accents, fn {name, hex} ->
                   {:ok, color} = Color.parse(hex)
                   {name, color}
                 end)

  @gray_shades Map.new(@gray, fn {shade, hex} ->
                 {:ok, color} = Color.parse(hex)
                 {shade, color.css}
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
