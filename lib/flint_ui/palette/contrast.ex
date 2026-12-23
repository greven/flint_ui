defmodule FlintUI.Palette.Contrast do
  @moduledoc """
  A high-contrast palette.

  The Tailwind hues with their lightness spread widened around each core
  (`:spread` in `FlintUI.Palette.Color.transform/3`), so dark shades go
  darker for text on light chrome while cores keep their character. The
  `gray` ramp is achromatic with hand-tuned steps: a near-black `950` for
  the dark chrome base and stronger separation between the text tiers.
  """

  use FlintUI.Palette

  alias FlintUI.Palette.{Color, Tailwind}

  @opts [
    spread: 1.3,
    gray_chroma: 0.0,
    gray_lightness: %{
      50 => 0.99,
      100 => 0.97,
      200 => 0.94,
      300 => 0.85,
      400 => 0.7,
      500 => 0.55,
      600 => 0.42,
      700 => 0.3,
      800 => 0.22,
      900 => 0.15,
      950 => 0.09
    }
  ]

  @impl true
  def shades(color), do: Color.transform(Tailwind, color, @opts)
end
