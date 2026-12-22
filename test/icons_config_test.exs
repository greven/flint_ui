defmodule FlintUI.IconsConfigTest do
  use ExUnit.Case, async: false

  alias FlintUI.Icons

  setup do
    previous = Application.get_env(:flint_ui, :semantic_icons)

    on_exit(fn ->
      case previous do
        nil -> Application.delete_env(:flint_ui, :semantic_icons)
        value -> Application.put_env(:flint_ui, :semantic_icons, value)
      end
    end)
  end

  defp configure(value), do: Application.put_env(:flint_ui, :semantic_icons, value)

  test "remaps a built-in glyph per set" do
    configure(%{close: %{lucide_icons: "x-mark"}})

    assert Icons.semantic_name(:lucide_icons, :close) == "x-mark"
    assert Icons.semantic_name(:heroicons, :close) == "x-mark"
    assert Icons.semantic_name(:phosphor_icons, :close) == "x"
  end

  test "adds a key" do
    configure(%{brand: %{lucide_icons: "badge-check", heroicons: "check-badge"}})

    assert :brand in Icons.semantic_keys()
    assert Icons.semantic_name(:heroicons, :brand) == "check-badge"
  end

  test "a nil key removes it and a nil mapping removes one set" do
    configure(%{close: nil, copy: %{heroicons: nil}})

    refute :close in Icons.semantic_keys()
    assert Icons.semantic_name(:heroicons, :copy) == nil
    assert Icons.semantic_name(:lucide_icons, :copy) == "copy"
  end

  test "rejects sets that cannot supply semantic glyphs" do
    configure(%{close: %{simple_icons: "x"}})

    assert_raise ArgumentError, ~r/which cannot provide semantic glyphs/, fn ->
      Icons.semantic_keys()
    end
  end

  test "rejects a config that is not a map" do
    configure(close: :x)

    assert_raise ArgumentError, ~r/must be a map/, fn ->
      Icons.semantic_keys()
    end
  end

  test "rejects malformed mappings" do
    configure(%{close: %{"lucide" => "x"}})

    assert_raise ArgumentError, ~r/invalid mapping/, fn ->
      Icons.semantic_keys()
    end
  end
end
