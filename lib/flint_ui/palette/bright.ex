defmodule FlintUI.Palette.Bright do
  @moduledoc """
  A higher-chroma palette with cool, blue-leaning neutrals.
  """

  use FlintUI.Palette

  alias FlintUI.Palette.{Color, Tailwind}

  @opts [chroma: 1.15, gray_chroma: 0.012, gray_hue: 250.0]

  @impl true
  def shades(color), do: Color.transform(Tailwind, color, @opts)
end
