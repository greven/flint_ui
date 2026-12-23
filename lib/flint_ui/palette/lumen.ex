defmodule FlintUI.Palette.Lumen do
  @moduledoc """
  An interface-oriented palette built from Radix Colors.

  Radix scales are designed around interface roles rather than uniform
  lightness. Lumen keeps that intent: step 9 (solid) lands on each hue's
  FlintUI core shade, light steps supply backgrounds, borders, hover, and text
  shades, and dark step 1 supplies the 950 endpoint. The gray ramp uses
  Radix's slate neutral, with step 11 at 700 for readable light-scheme body
  text.

  The public palette name is Lumen. Colors are vendored from
  [Radix Colors](https://github.com/radix-ui/colors) (MIT), Copyright
  (c) 2021-2022 Modulz and 2022-Present WorkOS. See
  priv/licenses/radix-colors.txt.
  """

  use FlintUI.Palette

  alias FlintUI.Palette.Color

  @stops %{
    red: [
      {50, "#fffcfc"},
      {100, "#fff7f7"},
      {200, "#feebec"},
      {300, "#ffdbdc"},
      {400, "#ffcdce"},
      {500, "#f4a9aa"},
      {600, "#e5484d"},
      {700, "#dc3e42"},
      {800, "#ce2c31"},
      {900, "#641723"},
      {950, "#191111"}
    ],
    orange: [
      {50, "#fefcfb"},
      {100, "#fff7ed"},
      {200, "#ffefd6"},
      {300, "#ffdfb5"},
      {400, "#ffd19a"},
      {500, "#f5ae73"},
      {600, "#f76b15"},
      {700, "#ef5f00"},
      {800, "#cc4e00"},
      {900, "#582d1d"},
      {950, "#17120e"}
    ],
    amber: [
      {50, "#fefdfb"},
      {100, "#fefbe9"},
      {200, "#fff7c2"},
      {300, "#ffee9c"},
      {400, "#fbe577"},
      {500, "#ffc53d"},
      {600, "#ffba18"},
      {700, "#ab6400"},
      {800, "#4f3422"},
      {900, "#1d180f"},
      {950, "#16120c"}
    ],
    yellow: [
      {50, "#fdfdf9"},
      {100, "#fefce9"},
      {200, "#fffab8"},
      {300, "#fff394"},
      {400, "#ffe770"},
      {500, "#ffe629"},
      {600, "#ffdc00"},
      {700, "#9e6c00"},
      {800, "#473b1f"},
      {900, "#1b180f"},
      {950, "#14120b"}
    ],
    lime: [
      {50, "#fcfdfa"},
      {100, "#f8faf3"},
      {200, "#eef6d6"},
      {300, "#e2f0bd"},
      {400, "#d3e7a6"},
      {500, "#abc978"},
      {600, "#bdee63"},
      {700, "#b0e64c"},
      {800, "#5c7c2f"},
      {900, "#37401c"},
      {950, "#11130c"}
    ],
    green: [
      {50, "#fbfefc"},
      {100, "#f4fbf6"},
      {200, "#e6f6eb"},
      {300, "#d6f1df"},
      {400, "#c4e8d1"},
      {500, "#8eceaa"},
      {600, "#5bb98b"},
      {700, "#30a46c"},
      {800, "#2b9a66"},
      {900, "#193b2d"},
      {950, "#0e1512"}
    ],
    emerald: [
      {50, "#fbfefd"},
      {100, "#f4fbf7"},
      {200, "#e6f7ed"},
      {300, "#d6f1e3"},
      {400, "#c3e9d7"},
      {500, "#8bceb6"},
      {600, "#56ba9f"},
      {700, "#29a383"},
      {800, "#26997b"},
      {900, "#1d3b31"},
      {950, "#0d1512"}
    ],
    teal: [
      {50, "#fafefd"},
      {100, "#f3fbf9"},
      {200, "#e0f8f3"},
      {300, "#ccf3ea"},
      {400, "#b8eae0"},
      {500, "#83cdc1"},
      {600, "#53b9ab"},
      {700, "#12a594"},
      {800, "#0d9b8a"},
      {900, "#0d3d38"},
      {950, "#0d1514"}
    ],
    cyan: [
      {50, "#fafdfe"},
      {100, "#f2fafb"},
      {200, "#def7f9"},
      {300, "#caf1f6"},
      {400, "#b5e9f0"},
      {500, "#7dcedc"},
      {600, "#3db9cf"},
      {700, "#00a2c7"},
      {800, "#0797b9"},
      {900, "#0d3c48"},
      {950, "#0b161a"}
    ],
    sky: [
      {50, "#f9feff"},
      {100, "#f1fafd"},
      {200, "#e1f6fd"},
      {300, "#d1f0fa"},
      {400, "#bee7f5"},
      {500, "#8dcae3"},
      {600, "#60b3d7"},
      {700, "#7ce2fe"},
      {800, "#74daf8"},
      {900, "#1d3e56"},
      {950, "#0d141f"}
    ],
    blue: [
      {50, "#fbfdff"},
      {100, "#f4faff"},
      {200, "#e6f4fe"},
      {300, "#d5efff"},
      {400, "#c2e5ff"},
      {500, "#8ec8f6"},
      {600, "#0090ff"},
      {700, "#0588f0"},
      {800, "#0d74ce"},
      {900, "#113264"},
      {950, "#0d1520"}
    ],
    indigo: [
      {50, "#fdfdfe"},
      {100, "#f7f9ff"},
      {200, "#edf2fe"},
      {300, "#e1e9ff"},
      {400, "#d2deff"},
      {500, "#abbdf9"},
      {600, "#3e63dd"},
      {700, "#3358d4"},
      {800, "#3a5bc7"},
      {900, "#1f2d5c"},
      {950, "#11131f"}
    ],
    violet: [
      {50, "#fdfcfe"},
      {100, "#faf8ff"},
      {200, "#f4f0fe"},
      {300, "#ebe4ff"},
      {400, "#e1d9ff"},
      {500, "#c2b5f5"},
      {600, "#6e56cf"},
      {700, "#654dc4"},
      {800, "#6550b9"},
      {900, "#2f265f"},
      {950, "#14121f"}
    ],
    purple: [
      {50, "#fefcfe"},
      {100, "#fbf7fe"},
      {200, "#f7edfe"},
      {300, "#f2e2fc"},
      {400, "#ead5f9"},
      {500, "#d1afec"},
      {600, "#8e4ec6"},
      {700, "#8347b9"},
      {800, "#8145b5"},
      {900, "#402060"},
      {950, "#18111b"}
    ],
    fuchsia: [
      {50, "#fefcff"},
      {100, "#fdf7fd"},
      {200, "#fbebfb"},
      {300, "#f7def8"},
      {400, "#f2d1f3"},
      {500, "#deade3"},
      {600, "#ab4aba"},
      {700, "#a144af"},
      {800, "#953ea3"},
      {900, "#53195d"},
      {950, "#181118"}
    ],
    pink: [
      {50, "#fffcfe"},
      {100, "#fef7fb"},
      {200, "#fee9f5"},
      {300, "#fbdcef"},
      {400, "#f6cee7"},
      {500, "#e7acd0"},
      {600, "#d6409f"},
      {700, "#cf3897"},
      {800, "#c2298a"},
      {900, "#651249"},
      {950, "#191117"}
    ],
    rose: [
      {50, "#fffcfd"},
      {100, "#fef7f9"},
      {200, "#ffe9f0"},
      {300, "#fedce7"},
      {400, "#facedd"},
      {500, "#eaacc3"},
      {600, "#e93d82"},
      {700, "#df3478"},
      {800, "#cb1d63"},
      {900, "#621639"},
      {950, "#191114"}
    ],
    gray: [
      {50, "#fcfcfd"},
      {100, "#f9f9fb"},
      {200, "#f0f0f3"},
      {300, "#e8e8ec"},
      {400, "#cdced6"},
      {500, "#b9bbc6"},
      {600, "#8b8d98"},
      {700, "#60646c"},
      {800, "#1c2024"},
      {900, "#18191b"},
      {950, "#111113"}
    ]
  }

  @shades Map.new(@stops, fn {hue, stops} -> {hue, Color.from_stops(stops)} end)

  @impl true
  def shades(hue), do: Map.fetch!(@shades, hue)
end
