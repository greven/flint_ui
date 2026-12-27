defmodule FlintUI.UtilitiesTest do
  use ExUnit.Case, async: true

  alias FlintUI.Palette
  alias FlintUI.Utilities

  test "exposes palette hues alongside the semantic colors" do
    classes = MapSet.new(Utilities.classes(), & &1.class)

    for name <- Palette.role_names() ++ Palette.hue_names() do
      for {prefix, suffix} <- [
            {"tone", ""},
            {"bg", ""},
            {"bg", "-soft"},
            {"text", ""},
            {"text", "-on"},
            {"border", ""},
            {"border", "-soft"}
          ] do
        assert "fl-#{prefix}-#{name}#{suffix}" in classes
      end
    end
  end

  test "exposes every palette shade for background, text, and border" do
    declarations = Map.new(Utilities.classes(), &{&1.class, &1.declaration})

    for hue <- Palette.hue_names(), shade <- Palette.shade_keys() do
      token = "var(--fl-color-#{hue}-#{shade})"

      assert declarations["fl-bg-#{hue}-#{shade}"] == "background-color: #{token}"
      assert declarations["fl-text-#{hue}-#{shade}"] == "color: #{token}"
      assert declarations["fl-border-#{hue}-#{shade}"] == "border-color: #{token}"
    end
  end

  test "exposes viewport unit sizing keywords" do
    declarations = Map.new(Utilities.classes(), &{&1.class, &1.declaration})

    width_keywords = [
      {"screen", "100vw"},
      {"dvw", "100dvw"},
      {"svw", "100svw"},
      {"lvw", "100lvw"}
    ]

    height_keywords = [
      {"screen", "100vh"},
      {"dvh", "100dvh"},
      {"svh", "100svh"},
      {"lvh", "100lvh"}
    ]

    for {prefix, property, keywords} <- [
          {"w", "inline-size", width_keywords},
          {"min-w", "min-inline-size", width_keywords},
          {"max-w", "max-inline-size", width_keywords},
          {"h", "block-size", height_keywords},
          {"min-h", "min-block-size", height_keywords},
          {"max-h", "max-block-size", height_keywords}
        ],
        {keyword, unit} <- keywords do
      assert declarations["fl-#{prefix}-#{keyword}"] == "#{property}: #{unit}"
    end
  end

  test "exposes the animation direction modifier" do
    declarations = Map.new(Utilities.classes(), &{&1.class, &1.declaration})

    assert declarations["fl-animate-reverse"] == "animation-direction: reverse"
  end

  test "keeps utility source order in the JIT so modifiers override shorthands" do
    css =
      FlintUI.JIT.compile_source(
        "fl-animate-spin fl-animate-reverse",
        plugins: [FlintUI.JIT.Plugins.Utilities],
        icon_sets: %{}
      )

    {spin, _} = :binary.match(css, ".fl-animate-spin {")
    {reverse, _} = :binary.match(css, ".fl-animate-reverse {")
    {reduced_motion, _} = :binary.match(css, "@media (prefers-reduced-motion: reduce)")

    assert spin < reverse
    assert spin < reduced_motion
  end

  test "dark: variant emits explicit attribute and system preference rules" do
    css =
      FlintUI.JIT.compile_source(
        "dark:fl-hidden",
        plugins: [FlintUI.JIT.Plugins.Utilities],
        icon_sets: %{}
      )

    assert css =~ ~s{[data-color-scheme="dark"] .dark\\:fl-hidden}
    assert css =~ ~s{.dark\\:fl-hidden[data-color-scheme="dark"]}
    assert css =~ "@media (prefers-color-scheme: dark)"
    assert css =~ ~s{:root:not([data-color-scheme="light"]) .dark\\:fl-hidden}
  end

  test "light: variant emits explicit attribute and system preference rules" do
    css =
      FlintUI.JIT.compile_source(
        "light:fl-block",
        plugins: [FlintUI.JIT.Plugins.Utilities],
        icon_sets: %{}
      )

    assert css =~ ~s{[data-color-scheme="light"] .light\\:fl-block}
    assert css =~ ~s{.light\\:fl-block[data-color-scheme="light"]}
    assert css =~ "@media (prefers-color-scheme: light)"
    assert css =~ ~s{:root:not([data-color-scheme="dark"]) .light\\:fl-block}
  end

  test "dark: variant works with color utilities" do
    css =
      FlintUI.JIT.compile_source(
        "dark:fl-bg-primary",
        plugins: [FlintUI.JIT.Plugins.Utilities],
        icon_sets: %{}
      )

    assert css =~ ~s{[data-color-scheme="dark"] .dark\\:fl-bg-primary}
    assert css =~ "@media (prefers-color-scheme: dark)"
    assert css =~ "background-color"
  end
end
