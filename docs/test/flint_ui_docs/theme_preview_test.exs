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
end
