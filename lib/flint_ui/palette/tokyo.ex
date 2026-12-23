defmodule FlintUI.Palette.Tokyo do
  @moduledoc """
  The Tokyo Night palette, shortened to Tokyo.

  Accents from Tokyo Night's Night style are expanded into eleven-shade ramps
  in OKLCH (`FlintUI.Palette.Color.from_stops/1`). Hues the theme does not
  define rotate a neighbouring accent instead of inventing an unrelated color.
  Accents pin at both `400` (dark-scheme text) and `600` (the core fill).

  The `gray` ramp uses Tokyo Night's foreground and background colors. Its
  lightest step extends to white, while `200` uses `fg_dark` so dark-scheme
  body text remains readable against the Night backgrounds.

  Colors from [Tokyo Night](https://github.com/folke/tokyonight.nvim)
  (Apache-2.0). See `priv/licenses/tokyonight.txt`.
  """

  use FlintUI.Palette

  alias FlintUI.Palette.Color

  # Tokyo Night Night inherits these accents from Storm.
  @accents %{
    red: "#db4b4b",
    rose: "#f7768e",
    orange: "#ff9e64",
    yellow: "#e0af68",
    green: "#9ece6a",
    mint: "#73daca",
    teal: "#1abc9c",
    cyan: "#2ac3de",
    sky: "#7dcfff",
    blue: "#7aa2f7",
    lavender: "#bb9af7",
    purple: "#9d7cd8",
    magenta: "#ff007c"
  }

  # Portable hue -> {accent, hue rotation in degrees}.
  @mapping %{
    red: {:red, 0},
    orange: {:orange, 0},
    amber: {:yellow, -10},
    yellow: {:yellow, 0},
    lime: {:green, -20},
    green: {:green, 0},
    emerald: {:mint, -25},
    teal: {:teal, 0},
    cyan: {:cyan, 0},
    sky: {:sky, 0},
    blue: {:blue, 0},
    indigo: {:blue, 8},
    violet: {:lavender, -14},
    purple: {:purple, 0},
    fuchsia: {:magenta, -35},
    pink: {:magenta, -10},
    rose: {:rose, 0}
  }

  @gray [
    {50, "#ffffff"},
    {100, "#c0caf5"},
    {200, "#a9b1d6"},
    {300, "#737aa2"},
    {400, "#565f89"},
    {500, "#414868"},
    {600, "#3b4261"},
    {700, "#292e42"},
    {800, "#1a1b26"},
    {900, "#16161e"},
    {950, "#0c0e14"}
  ]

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
    hue = :math.fmod(h + rotation + 360, 360)
    color = Color.format(l, c, hue)
    Color.from_stops(Enum.map(@pins, &{&1, color}))
  end
end
