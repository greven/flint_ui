defmodule FlintUIDocs.ThemePreviewTest do
  use ExUnit.Case, async: true

  alias FlintUIDocs.ThemePreview
  alias FlintUI.Preset

  defp option_values(field) do
    options =
      if field in ThemePreview.color_fields() do
        ThemePreview.color_options(field)
      else
        case field do
          :theme -> ThemePreview.theme_options()
          :scheme -> ThemePreview.scheme_options()
          :icon_set -> Enum.map(Preset.values(:icon_set), &%{value: &1})
          :radius -> ThemePreview.radius_options()
          :size -> ThemePreview.size_options()
          :button_variant -> ThemePreview.button_variant_options()
          :button_depth -> ThemePreview.depth_options()
          :card_variant -> ThemePreview.card_variant_options()
          :card_depth -> ThemePreview.depth_options()
          :input_variant -> ThemePreview.input_variant_options()
          :body_font -> ThemePreview.body_font_options()
          :heading_font -> ThemePreview.heading_font_options()
          :code_font -> ThemePreview.code_font_options()
          _ -> ThemePreview.field_options(field)
        end
      end

    Enum.map(options, & &1.value)
  end

  test "matches the library preset defaults" do
    assert ThemePreview.defaults() == Preset.defaults()
  end

  test "resolves body font labels from the catalogue" do
    assert ThemePreview.body_font_label("system") == "System"
    assert ThemePreview.body_font_label("bricolage-grotesque") == "Bricolage Grotesque"
  end

  test "settings_from_params applies valid settings and ignores invalid values" do
    params = %{
      "theme" => "mono",
      "scheme" => "dark",
      "radius" => "0.5rem",
      "size" => "huge",
      "primary" => "not-a-hue"
    }

    settings = ThemePreview.from_params(params)

    assert settings.theme == "mono"
    assert settings.scheme == "dark"
    assert settings.radius == "0.5rem"
    assert settings.size == ThemePreview.defaults().size
    assert settings.primary == ThemePreview.defaults().primary
  end

  test "from_params merges over a base instead of resetting other fields" do
    base = %{ThemePreview.defaults() | size: "lg"}

    settings = ThemePreview.from_params(%{"theme" => "mono", "size" => "nope"}, base)

    assert settings.theme == "mono"
    assert settings.size == "lg"
  end

  test "from_preset restores a full preset and ignores malformed codes" do
    settings = %{
      ThemePreview.defaults()
      | scheme: "light",
        theme: "modern",
        icon_set: "phosphor",
        radius: "0.75rem",
        size: "xl",
        button_variant: "outline",
        button_depth: "false",
        card_variant: "strong",
        card_depth: "false",
        input_variant: "filled",
        primary: "violet",
        neutral: "zinc",
        success: "emerald",
        info: "cyan",
        warning: "amber",
        danger: "rose"
    }

    assert settings |> Preset.encode() |> ThemePreview.from_preset() == settings
    assert ThemePreview.from_preset("not-a-preset") == %{}
    assert ThemePreview.from_preset(nil) == %{}
  end

  test "every builder option round-trips through a preset" do
    for field <- ThemePreview.fields(), value <- option_values(field) do
      settings = Map.put(ThemePreview.defaults(), field, value)
      assert settings |> Preset.encode() |> ThemePreview.from_preset() == settings
    end
  end

  test "theme presets are complete settings over the defaults" do
    mono = %{
      Preset.defaults()
      | theme: "mono",
        body_font: "geist",
        code_font: "geist-mono",
        primary: "neutral",
        focus_color: "primary",
        radius: "0.75rem",
        button_variant: "solid"
    }

    assert ThemePreview.theme_settings("mono") == mono

    assert ThemePreview.theme_settings("modern") == %{
             Preset.defaults()
             | theme: "modern",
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

    assert ThemePreview.theme_settings("mocha") == %{
             Preset.defaults()
             | theme: "mocha",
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

    assert ThemePreview.theme_settings("paper") == %{
             Preset.defaults()
             | theme: "paper",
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

    assert ThemePreview.theme_settings("default") == Preset.defaults()

    presets = ThemePreview.theme_presets()
    assert Map.keys(presets) |> Enum.sort() == ~w(default mocha modern mono paper)
    assert presets["mono"] == mono
    assert presets["default"] == Preset.defaults()

    assert ThemePreview.swatch(:primary, "neutral") == "var(--fl-color-neutral)"
  end
end
