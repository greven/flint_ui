defmodule FlintUI.UtilitiesTest do
  use ExUnit.Case, async: true

  alias FlintUI.Utilities

  test "exposes gray alongside the semantic colors without its shade scale" do
    classes = MapSet.new(Utilities.classes(), & &1.class)

    for class <- ~w(
          fl-tone-gray
          fl-bg-gray fl-bg-gray-soft
          fl-text-gray fl-text-gray-on
          fl-border-gray fl-border-gray-soft
        ) do
      assert class in classes
    end

    refute Enum.any?(classes, &Regex.match?(~r/^fl-(bg|text|border|tone)-gray-\d+$/, &1))
  end
end
