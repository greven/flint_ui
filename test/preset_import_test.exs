defmodule FlintUI.PresetImportTest do
  use ExUnit.Case, async: true

  import Igniter.Test

  alias FlintUI.{Preset, Theme}
  alias Mix.Tasks.Flint.Preset.Import

  defp mono_code do
    settings = Map.merge(Preset.defaults(), Theme.settings_for(:mono))
    Preset.encode(settings)
  end

  defp project_with_app_css do
    test_project()
    |> Igniter.create_new_file(
      "assets/css/app.css",
      "@import \"tailwindcss\";\n@import \"./flint.css\";\n"
    )
  end

  defp content(igniter, path) do
    igniter.rewrite
    |> Rewrite.source!(path)
    |> Rewrite.Source.get(:content)
  end

  test "rejects an invalid code" do
    assert_raise Mix.Error, ~r/Invalid preset code/, fn ->
      test_project()
      |> Igniter.compose_task(Import, ["not-a-code"])
      |> apply_igniter!()
    end
  end

  test "writes the token layer to a preset stylesheet and imports it" do
    igniter =
      project_with_app_css()
      |> Igniter.compose_task(Import, [mono_code()])
      |> apply_igniter!()

    css = content(igniter, "assets/css/flint-preset.css")

    assert css =~ "--fl-radius: 0.75rem;"
    assert css =~ "--fl-color-primary: var(--fl-color-neutral);"
    assert css =~ ~s(--fl-font-sans: "Geist")
    assert css =~ "--fl-focus-ring-color: var(--fl-color-primary);"
    assert css =~ ~s(@import url("https://fonts.googleapis.com)
    refute css =~ "button_variant"

    app_css = content(igniter, "assets/css/app.css")
    assert app_css =~ ~s(@import "./flint.css";\n@import "./flint-preset.css";)
  end

  test "writes prop defaults and the icon set to config" do
    code =
      Preset.encode(%{
        Preset.defaults()
        | size: "lg",
          button_variant: "solid",
          button_depth: "false",
          button_uppercase: "true",
          icon_set: "phosphor",
          scheme: "dark"
      })

    igniter =
      project_with_app_css()
      |> Igniter.compose_task(Import, [code])

    assert_has_task(igniter, "flint.icons.generate", ["--semantic"])

    igniter = apply_igniter!(igniter)
    config = content(igniter, "config/config.exs")

    assert config =~ "defaults:"
    assert config =~ ~s(button_variant: "solid")
    assert config =~ "button_depth: false"
    assert config =~ "button_uppercase: true"
    assert config =~ ~s(size: "lg")
    assert config =~ "icon_set: :phosphor_icons"

    assert content(igniter, "assets/css/flint-preset.css") =~ "color-scheme: dark;"
  end

  test "a default code writes an empty stylesheet and no config" do
    igniter =
      project_with_app_css()
      |> Igniter.compose_task(Import, [Preset.encode(Preset.defaults())])

    assert_has_notice(igniter, "The code matches the defaults; wrote an empty preset stylesheet.")

    igniter = apply_igniter!(igniter)

    assert content(igniter, "assets/css/flint-preset.css") =~ "Preset overrides"
    assert_unchanged(igniter, "config/config.exs")
  end

  test "renders a non-default palette's ramps into the preset stylesheet" do
    code = Preset.encode(%{Preset.defaults() | palette: "contrast"})

    igniter =
      project_with_app_css()
      |> Igniter.compose_task(Import, [code])
      |> apply_igniter!()

    css = content(igniter, "assets/css/flint-preset.css")
    assert css =~ ":root {"
    assert css =~ "--fl-color-red-500:"
    refute css =~ "data-palette"
  end

  test "renders the background cranks into the preset stylesheet" do
    code =
      Preset.encode(%{
        Preset.defaults()
        | background_light: "deep",
          background_dark: "bright"
      })

    igniter =
      project_with_app_css()
      |> Igniter.compose_task(Import, [code])
      |> apply_igniter!()

    css = content(igniter, "assets/css/flint-preset.css")
    assert css =~ "--fl-surface-page-tint: 4%;"
    assert css =~ "--fl-surface-page-lift: 4%;"
  end

  test "renders the typography cranks into the preset stylesheet" do
    code =
      Preset.encode(%{
        Preset.defaults()
        | font_size: "compact",
          tracking: "tight",
          leading: "relaxed",
          type_scale: "fluid"
      })

    igniter =
      project_with_app_css()
      |> Igniter.compose_task(Import, [code])
      |> apply_igniter!()

    css = content(igniter, "assets/css/flint-preset.css")
    assert css =~ "--fl-font-size-factor: 0.875;"
    assert css =~ "--fl-font-tracking-offset: -0.025em;"
    assert css =~ "--fl-line-height-factor: 1.1;"
    assert css =~ "--fl-font-size-md: calc(clamp("
  end

  test "font imports cover only the downloadable fonts in use" do
    imports = FlintUI.Theme.CSS.font_imports(%{body_font: "geist", code_font: "geist-mono"})
    assert length(imports) == 2
    assert Enum.all?(imports, &String.starts_with?(&1, "@import url("))

    assert FlintUI.Theme.CSS.font_imports(%{body_font: "system", heading_font: "system"}) == []

    assert FlintUI.Theme.CSS.font_imports(%{body_font: "geist", heading_font: "geist"})
           |> length() == 1
  end
end
