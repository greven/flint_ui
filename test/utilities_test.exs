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
end
