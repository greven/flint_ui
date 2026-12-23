defmodule FlintUI.ThemeTest do
  use ExUnit.Case, async: true

  alias FlintUI.Preset
  alias FlintUI.Theme
  alias FlintUI.Theme.CSS

  test "lists the shipped presets, default first" do
    assert Enum.map(Theme.themes(), & &1.name) == [:mono, :modern, :mocha, :paper]
    assert Theme.names() == [:mono, :modern, :mocha, :paper]
    assert Theme.presets() == [:default, :mono, :modern, :mocha, :paper]
  end

  test "declares the settings each preset changes" do
    assert Theme.settings_for(:mocha) == %{
             theme: "mocha",
             palette: "catppuccin",
             primary: "purple",
             info: "sky",
             body_font: "figtree",
             heading_font: "figtree",
             code_font: "jetbrains-mono",
             radius: "0.75rem",
             focus_color: "primary",
             button_variant: "solid",
             input_variant: "filled"
           }

    assert Theme.settings_for(:paper) == %{
             theme: "paper",
             primary: "red",
             neutral: "stone",
             body_font: "inter",
             heading_font: "newsreader",
             code_font: "ibm-plex-mono",
             radius: "0.375rem",
             leading: "relaxed",
             focus_color: "primary",
             card_variant: "soft"
           }

    assert Theme.settings_for(:modern) == %{
             theme: "modern",
             body_font: "space-grotesk",
             heading_font: "space-grotesk",
             code_font: "ibm-plex-mono",
             radius: "0rem",
             primary: "amber",
             neutral: "stone",
             focus: "outline",
             focus_color: "primary",
             motion: "reduced",
             elevation: "flat",
             button_variant: "solid",
             button_uppercase: "true",
             button_depth: "false",
             card_variant: "solid",
             card_depth: "false",
             input_variant: "outlined",
             tracking: "wide"
           }

    assert Theme.settings_for(:mono) == %{
             theme: "mono",
             body_font: "geist",
             code_font: "geist-mono",
             primary: "neutral",
             focus_color: "primary",
             radius: "0.75rem",
             button_variant: "solid"
           }

    assert Theme.settings_for("mono") == Theme.settings_for(:mono)
    assert Theme.settings_for(:default) == %{}
    assert Theme.settings_for("unknown") == %{}
  end

  test "a preset's code is the encoding of its settings" do
    for theme <- Theme.themes() do
      settings = Theme.settings_for(theme.name)
      assert Preset.decode(Preset.encode(settings)) == Map.merge(Preset.defaults(), settings)
      assert Preset.decode(Preset.encode(settings)).theme == Atom.to_string(theme.name)
    end
  end

  test "preset settings are valid preset values" do
    for theme <- Theme.themes(), {field, value} <- Theme.settings_for(theme.name) do
      assert Preset.valid_value?(field, value)
    end
  end

  test "renders only the token layer, skipping default values" do
    assert CSS.render(%{}, ":root") == ""
    assert CSS.render(Preset.defaults(), ":root") == ""

    css =
      CSS.render(
        %{
          body_font: "geist",
          code_font: "geist-mono",
          primary: "neutral",
          radius: "0.75rem",
          button_variant: "solid"
        },
        ~s([data-theme="mono"])
      )

    assert css =~ ~s([data-theme="mono"] {)
    assert css =~ ~s(--fl-font-sans: "Geist", ui-sans-serif, system-ui, sans-serif;)
    assert css =~ ~s(--fl-font-mono: "Geist Mono")
    assert css =~ "--fl-radius: 0.75rem;"
    assert css =~ "--fl-color-primary: var(--fl-color-neutral);"
    assert css =~ "--fl-color-primary-soft-border: var(--fl-color-neutral-soft-border);"

    # Component props never reach CSS.
    refute css =~ "button_variant"
    refute css =~ "solid"
  end

  test "renders hue aliases and neutral ramps" do
    css = CSS.render(%{primary: "violet", neutral: "slate"}, ":root")

    assert css =~ "--fl-color-primary: var(--fl-color-violet);"
    assert css =~ "--fl-color-primary-on: var(--fl-color-violet-on);"
    assert css =~ "--fl-color-gray-500:"
    refute css =~ "--fl-color-success"
  end

  test "renders a shipped preset part from its settings" do
    mono = Enum.find(Theme.themes(), &(&1.name == :mono))
    css = CSS.render_theme(mono)

    assert css =~ "/* Mono preset"
    assert css =~ "generated from its settings. */"
    assert css =~ ~s([data-theme="mono"] {)
    assert css =~ "--fl-focus-ring-color: var(--fl-color-primary);"

    modern = Enum.find(Theme.themes(), &(&1.name == :modern))
    assert CSS.render_theme(modern) =~ ~s([data-theme="modern"] {)

    mocha = Enum.find(Theme.themes(), &(&1.name == :mocha))
    css = CSS.render_theme(mocha)
    assert css =~ ~s([data-theme="mocha"] {)
    assert css =~ "--fl-color-primary: var(--fl-color-purple);"
    # The palette crank renders the Mocha ramps under the preset selector.
    assert css =~ "--fl-color-gray-950: oklch(18.2782% 0.0204 284.2039);"
    assert css =~ "--fl-color-red-500:"
  end

  test "renders the crank fields, skipping their defaults" do
    css =
      CSS.render(
        %{
          focus: "outline",
          focus_color: "neutral",
          motion: "none",
          surface: "violet",
          type_scale: "fluid",
          font_size: "large",
          tracking: "wide",
          leading: "relaxed",
          elevation: "deep",
          background_light: "deep",
          background_dark: "bright"
        },
        ":root"
      )

    assert css =~ "--fl-focus-ring-width: 2px;"
    assert css =~ "--fl-focus-ring-offset: 2px;"
    assert css =~ "--fl-focus-ring-color: var(--fl-color-neutral);"
    assert css =~ "--fl-duration-base: 0ms;"
    assert css =~ "--fl-motion-loop: paused;"

    assert css =~
             "--fl-surface-base: color-mix(in oklab, var(--fl-color-violet-950) var(--fl-surface-hue-strength, 100%), var(--fl-color-gray-950));"

    assert css =~ "--fl-font-size-md: calc(clamp("
    assert css =~ "--fl-font-size-factor: 1.125;"
    assert css =~ "--fl-font-tracking-offset: 0.025em;"
    assert css =~ "--fl-line-height-factor: 1.1;"
    assert css =~ "--fl-elevation-level: 3;"
    assert css =~ "--fl-elevation-step: 0.6;"
    assert css =~ "--fl-control-depth: 1.5;"
    assert css =~ "--fl-control-shadow: var(--fl-shadow-md);"
    assert css =~ "--fl-surface-page-tint: 4%;"
    assert css =~ "--fl-surface-page-lift: 4%;"

    # Surface strength tempers the hue via the shared percentage token.
    soft = CSS.render(%{surface: "violet", surface_strength: "soft"}, ":root")
    assert soft =~ "--fl-surface-hue-strength: 50%;"
    assert soft =~ "--fl-surface-base: color-mix(in oklab, var(--fl-color-violet-950)"

    subtle = CSS.render(%{surface: "violet", surface_strength: "subtle"}, ":root")
    assert subtle =~ "--fl-surface-hue-strength: 25%;"

    flat = CSS.render(%{elevation: "flat"}, ":root")
    assert flat =~ "--fl-card-shadow: 0 0 #0000;"
    assert flat =~ "--fl-control-shadow: 0 0 #0000;"
    assert flat =~ "--fl-elevation-level: 1;"

    # Defaults emit nothing.
    assert CSS.render(
             %{
               focus: "ring",
               motion: "full",
               surface: "neutral",
               surface_strength: "standard",
               type_scale: "static",
               font_size: "standard",
               tracking: "standard",
               leading: "standard",
               elevation: "standard",
               focus_color: "blue",
               background_light: "standard",
               background_dark: "standard"
             },
             ":root"
           ) == ""
  end

  test "focus color can follow the primary role" do
    css = CSS.render(%{focus_color: "primary"}, ":root")
    assert css =~ "--fl-focus-ring-color: var(--fl-color-primary);"

    assert CSS.client_declarations()["focus_color"]["primary"] == [
             ["--fl-focus-ring-color", "var(--fl-color-primary)"]
           ]
  end

  test "renders the palette ramps under the preset selector" do
    css = CSS.render(%{palette: "contrast"}, ~s([data-theme="x"]))

    assert css =~ ~s([data-theme="x"] {)
    assert css =~ "--fl-color-red-500:"
    refute css =~ "data-palette"
  end

  test "generates the manual attribute blocks from the same mappings" do
    blocks = CSS.attribute_blocks()

    assert blocks =~ ~s([data-focus="outline"] {)
    assert blocks =~ ~s([data-focus="inset"] {)
    assert blocks =~ ~s([data-type-scale="fluid"] {)
    # The default values map to no declarations, so no blocks.
    refute blocks =~ ~s([data-focus="ring"])
    refute blocks =~ ~s([data-type-scale="static"])
  end

  test "exposes the crank mappings for the client applier" do
    declarations = CSS.client_declarations()

    assert declarations["focus"]["outline"] == [
             ["--fl-focus-ring-width", "2px"],
             ["--fl-focus-ring-offset", "2px"],
             ["--fl-focus-ring-alpha", "100%"],
             ["--fl-focus-border-color", "initial"]
           ]

    assert declarations["focus"]["ring"] == []

    assert declarations["surface"]["violet"] == [
             [
               "--fl-surface-base",
               "color-mix(in oklab, var(--fl-color-violet-950) var(--fl-surface-hue-strength, 100%), var(--fl-color-gray-950))"
             ]
           ]

    assert declarations["surface_strength"]["standard"] == []

    assert declarations["surface_strength"]["soft"] == [
             ["--fl-surface-hue-strength", "50%"]
           ]

    assert declarations["surface_strength"]["subtle"] == [
             ["--fl-surface-hue-strength", "25%"]
           ]

    assert declarations["motion"]["full"] == []

    assert declarations["motion"]["reduced"] == [
             ["--fl-duration-fast", "75ms"],
             ["--fl-duration-base", "100ms"],
             ["--fl-duration-slow", "150ms"],
             ["--fl-motion-loop-duration", "2s"]
           ]

    assert declarations["motion"]["none"] == [
             ["--fl-duration-fast", "0ms"],
             ["--fl-duration-base", "0ms"],
             ["--fl-duration-slow", "0ms"],
             ["--fl-motion-loop", "paused"]
           ]

    assert declarations["background_light"]["deep"] == [["--fl-surface-page-tint", "4%"]]
    assert declarations["background_light"]["standard"] == []
    assert declarations["background_dark"]["bright"] == [["--fl-surface-page-lift", "4%"]]
    assert declarations["background_dark"]["standard"] == []

    assert declarations["font_size"]["compact"] == [["--fl-font-size-factor", "0.875"]]
    assert declarations["font_size"]["standard"] == []
    assert declarations["tracking"]["tight"] == [["--fl-font-tracking-offset", "-0.025em"]]
    assert declarations["leading"]["relaxed"] == [["--fl-line-height-factor", "1.1"]]

    # The fluid clamps compose with the size factor instead of overriding it.
    fluid_md =
      Enum.find_value(declarations["type_scale"]["fluid"], fn [prop, value] ->
        prop == "--fl-font-size-md" && value
      end)

    assert fluid_md =~ "clamp("
    assert fluid_md =~ "var(--fl-font-size-factor)"
  end
end
