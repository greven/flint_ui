defmodule FlintUI.PaletteTest do
  use ExUnit.Case, async: true

  alias FlintUI.Palette
  alias FlintUI.Palette.{Catppuccin, Color, Contrast, Lumen, Tailwind, Tokyo, Tone}

  test "tailwind is the default palette" do
    assert Palette.default().name == :tailwind
    assert Palette.default().module == Tailwind
  end

  test "every palette defines the eighteen portable hues" do
    for palette <- Palette.palettes() do
      assert palette.module.colors() == Palette.hues(),
             "#{palette.name} must define the shared hue vocabulary"
    end
  end

  test "every palette hue has the full shade range" do
    for palette <- Palette.palettes(), hue <- Palette.hues() do
      assert palette.module.shades(hue) |> Map.keys() |> Enum.sort() ==
               Palette.shade_keys() |> Enum.sort()
    end
  end

  test "tailwind shade values are oklch strings" do
    assert Tailwind.shades(:red)[600] == "oklch(57.7% 0.245 27.325)"
    assert Tailwind.shades(:pink)[500] == "oklch(65.6% 0.241 354.308)"
  end

  test "tailwind gray uses the neutral ramp so chrome starts achromatic" do
    assert Tailwind.shades(:gray)[600] == "oklch(43.9% 0 none)"
  end

  test "tailwind exposes every neutral ramp, default first" do
    assert Tailwind.neutral_ramps() |> hd() == :neutral
    assert :gray in Tailwind.neutral_ramps()
    assert Tailwind.neutral_shades(:neutral) == Tailwind.shades(:gray)
    assert Tailwind.neutral_shades(:gray)[600] == "oklch(44.6% 0.03 256.802)"
  end

  test "every core shade is part of the palette ramp" do
    for hue <- Palette.hues() do
      assert Palette.core_shade(hue) in Palette.shade_keys()
    end
  end

  test "contrast widens the lightness spread around each core" do
    # Cores keep their lightness; shades move away from them.
    {:ok, core} = Color.parse(Contrast.shades(:red)[600])
    {:ok, tailwind_core} = Color.parse(Tailwind.shades(:red)[600])
    assert_in_delta core.l, tailwind_core.l, 0.0001

    {:ok, dark} = Color.parse(Contrast.shades(:red)[950])
    {:ok, tailwind_dark} = Color.parse(Tailwind.shades(:red)[950])
    assert dark.l < tailwind_dark.l

    {:ok, light} = Color.parse(Contrast.shades(:red)[400])
    {:ok, tailwind_light} = Color.parse(Tailwind.shades(:red)[400])
    assert light.l > tailwind_light.l

    refute Contrast.shades(:blue)[950] == Tailwind.shades(:blue)[950]
  end

  test "contrast gray is achromatic with a near-black chrome base" do
    shades = Contrast.shades(:gray)

    {:ok, base} = Color.parse(shades[950])
    assert base.c == 0.0
    assert base.l < 0.1

    {:ok, light_text} = Color.parse(shades[700])
    {:ok, dark_text} = Color.parse(shades[200])
    assert light_text.l < 0.35
    assert dark_text.l > 0.9

    # The ramp stays monotonic from light to dark.
    lights =
      Enum.map(Palette.shade_keys(), fn shade ->
        {:ok, color} = Color.parse(shades[shade])
        color.l
      end)

    assert lights == Enum.sort(lights, :desc)
  end

  test "lumen keeps Radix solid steps at each core shade family" do
    for {hue, hex} <- [
          red: "#e5484d",
          amber: "#ffc53d",
          green: "#30a46c",
          teal: "#12a594",
          blue: "#0090ff"
        ] do
      css = elem(Color.parse(hex), 1).css
      assert Lumen.shades(hue)[Palette.core_shade(hue)] == css
    end
  end

  test "lumen gray uses Radix slate with readable text and dark endpoints" do
    assert Lumen.shades(:gray)[200] == elem(Color.parse("#f0f0f3"), 1).css
    assert Lumen.shades(:gray)[700] == elem(Color.parse("#60646c"), 1).css
    assert Lumen.shades(:gray)[900] == elem(Color.parse("#18191b"), 1).css
    assert Lumen.shades(:gray)[950] == elem(Color.parse("#111113"), 1).css
  end

  test "catppuccin gray is the Mocha neutral scale so chrome paints in Mocha" do
    assert Catppuccin.shades(:gray)[50] == "oklch(87.866% 0.0426 272.2767)"
    assert Catppuccin.shades(:gray)[200] == "oklch(75.0961% 0.0396 273.932)"
    assert Catppuccin.shades(:gray)[900] == "oklch(24.2867% 0.0304 283.911)"
    assert Catppuccin.shades(:gray)[950] == "oklch(18.2782% 0.0204 284.2039)"
  end

  test "catppuccin named accents pin their exact color at 400 and 600" do
    for {hue, hex} <- [red: "#f38ba8", purple: "#cba6f7", pink: "#f5c2e7", blue: "#89b4fa"] do
      css = elem(Color.parse(hex), 1).css
      assert Catppuccin.shades(hue)[400] == css
      assert Catppuccin.shades(hue)[600] == css
    end
  end

  test "catppuccin derives missing hues by rotating a neighbouring accent" do
    {:ok, peach} = Color.parse("#fab387")
    {:ok, orange} = Color.parse(Catppuccin.shades(:orange)[600])
    assert_in_delta orange.h, peach.h - 12, 0.01
    assert orange.css != peach.css
    assert Catppuccin.shades(:orange)[400] == Catppuccin.shades(:orange)[600]

    {:ok, mauve} = Color.parse("#cba6f7")
    {:ok, fuchsia} = Color.parse(Catppuccin.shades(:fuchsia)[600])
    assert_in_delta fuchsia.h, mauve.h + 18, 0.01
  end

  test "tokyo named accents pin their exact color at 400 and 600" do
    for {hue, hex} <- [
          red: "#db4b4b",
          rose: "#f7768e",
          teal: "#1abc9c",
          blue: "#7aa2f7",
          purple: "#9d7cd8"
        ] do
      css = elem(Color.parse(hex), 1).css
      assert Tokyo.shades(hue)[400] == css
      assert Tokyo.shades(hue)[600] == css
    end
  end

  test "tokyo derives missing hues by rotating a neighbouring accent" do
    {:ok, blue} = Color.parse("#7aa2f7")
    {:ok, indigo} = Color.parse(Tokyo.shades(:indigo)[600])
    assert_in_delta indigo.h, blue.h + 8, 0.01
  end

  test "tokyo gray uses Night foregrounds and backgrounds" do
    assert Tokyo.shades(:gray)[200] == elem(Color.parse("#a9b1d6"), 1).css
    assert Tokyo.shades(:gray)[800] == elem(Color.parse("#1a1b26"), 1).css
    assert Tokyo.shades(:gray)[950] == elem(Color.parse("#0c0e14"), 1).css
  end

  test "from_stops with a single 600 stop matches from_color" do
    for value <- ["#8b5cf6", "#f38ba8", "oklch(70% 0.15 250)"] do
      assert Color.from_stops([{600, value}]) == Color.from_color(value)
    end
  end

  test "from_color keeps its original ramp values" do
    assert Color.from_color("oklch(70% 0.15 250)") == %{
             50 => "oklch(98.5% 0.0225 250)",
             100 => "oklch(94.225% 0.0375 250)",
             200 => "oklch(88.525% 0.0675 250)",
             300 => "oklch(82.825% 0.0975 250)",
             400 => "oklch(77.125% 0.1275 250)",
             500 => "oklch(72.85% 0.1425 250)",
             600 => "oklch(70% 0.15 250)",
             700 => "oklch(63.55% 0.1425 250)",
             800 => "oklch(54.95% 0.1275 250)",
             900 => "oklch(46.35% 0.105 250)",
             950 => "oklch(37.75% 0.0825 250)"
           }
  end

  test "from_stops pins stops exactly and interpolates between them" do
    shades = Color.from_stops([{400, "oklch(80% 0.1 30)"}, {700, "oklch(50% 0.2 30)"}])

    assert shades[400] == "oklch(80% 0.1 30)"
    assert shades[700] == "oklch(50% 0.2 30)"

    {:ok, third} = Color.parse(shades[500])
    assert_in_delta third.l, 0.7, 0.001
    assert_in_delta third.c, 0.1333, 0.001

    {:ok, two_thirds} = Color.parse(shades[600])
    assert_in_delta two_thirds.l, 0.6, 0.001
    assert_in_delta two_thirds.c, 0.1667, 0.001
  end

  test "from_stops interpolates hues along the shortest arc" do
    shades = Color.from_stops([{400, "oklch(70% 0.1 350)"}, {600, "oklch(70% 0.1 10)"}])

    {:ok, mid} = Color.parse(shades[500])
    assert_in_delta mid.h, 0.0, 0.01
  end

  test "from_stops extends beyond the outermost stops" do
    shades = Color.from_stops([{400, "#f38ba8"}])

    assert shades[400] == elem(Color.parse("#f38ba8"), 1).css
    {:ok, lightest} = Color.parse(shades[50])
    {:ok, darkest} = Color.parse(shades[950])
    assert lightest.l > 0.9
    assert darkest.l < 0.45
  end

  test "from_stops rejects invalid stops" do
    for stops <- [
          [],
          [{999, "#ffffff"}],
          [{400, "#ffffff"}, {400, "#000000"}],
          [{400, "not-a-color"}],
          [:nope]
        ] do
      assert_raise ArgumentError, fn -> apply(Color, :from_stops, [stops]) end
    end
  end

  test "every palette's shades stay parseable for tone scoring" do
    for palette <- Palette.palettes(),
        hue <- Palette.hues(),
        {_shade, value} <- palette.module.shades(hue) do
      assert {:ok, _} = Color.parse(value)
      assert is_float(Tone.luminance(value))
    end
  end

  test "semantic roles resolve to shared hues" do
    assert Palette.role_names() == ~w(primary neutral info success warning danger)
    assert Palette.role_hue(:primary) == :blue
    assert Palette.role_hue(:info) == :blue
    assert Palette.role_hue(:success) == :green
    assert Palette.role_hue(:warning) == :yellow
    assert Palette.role_hue(:danger) == :red
    assert Palette.role_hue(:neutral) == nil
  end

  test "presets put the implicit default first and omit its source name" do
    assert Palette.presets() == [:default, :contrast, :catppuccin, :lumen, :tokyo]
    refute :tailwind in Palette.presets()
  end

  test "build/1 maps shade keys in order" do
    assert Palette.build(["a", "b"]) == %{50 => "a", 100 => "b"}
  end
end
