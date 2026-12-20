defmodule FlintUIDocs.FontsTest do
  use ExUnit.Case, async: true

  alias FlintUIDocs.Fonts
  alias FlintUI.Preset

  test "catalogue ids match the preset values for each role" do
    ids = Enum.map(Fonts.catalog(), & &1.id)

    assert ids == Enum.uniq(ids)
    assert Enum.map(Fonts.options(:body), & &1.value) == Preset.values(:body_font)
    assert Enum.map(Fonts.options(:heading), & &1.value) == Preset.values(:heading_font)
    assert Enum.map(Fonts.options(:code), & &1.value) == Preset.values(:code_font)
  end

  test "every downloadable font has a stack and stylesheet" do
    for font <- Fonts.catalog(), font.id not in ["system", "system-mono"] do
      assert is_binary(font.stack)
      assert String.starts_with?(font.stylesheet, "https://fonts.googleapis.com/")
    end
  end
end
