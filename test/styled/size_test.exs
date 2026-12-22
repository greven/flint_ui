defmodule FlintUI.Styled.SizeTest do
  use ExUnit.Case, async: true

  alias FlintUI.Styled.Size

  test "keeps scale values and returns nil for custom sizes" do
    assert Size.scale("xs") == "xs"
    assert Size.scale("sm") == "sm"
    assert Size.scale("md") == "md"
    assert Size.scale("lg") == "lg"
    assert Size.scale("xl") == "xl"
    assert Size.scale(40) == nil
    assert Size.scale("2.5rem") == nil
  end

  test "converts numeric pixels and numeric strings to rem declarations" do
    assert Size.style(40, "--fl-icon-size") == "--fl-icon-size: 2.5rem"
    assert Size.style("32", "--fl-flag-size") == "--fl-flag-size: 2rem"
    assert Size.style(16, "--fl-x") == "--fl-x: 1rem"
    assert Size.style("2.5rem", "--fl-flag-size") == nil
    assert Size.style(nil, "--fl-x") == nil
  end

  test "resolves rail presets to a data hook" do
    assert Size.resolve_rail("sm", "--fl-shell-sidebar-size") == {"sm", nil}
    assert Size.resolve_rail("md", "--fl-shell-sidebar-size") == {"md", nil}
    assert Size.resolve_rail("lg", "--fl-shell-sidebar-size") == {"lg", nil}
  end

  test "converts a numeric rail size to a rem custom property" do
    assert Size.resolve_rail(320, "--fl-shell-sidebar-size") ==
             {nil, "--fl-shell-sidebar-size: 20rem"}

    assert Size.resolve_rail("240", "--fl-shell-aside-size") ==
             {nil, "--fl-shell-aside-size: 15rem"}
  end

  test "uses an arbitrary CSS length as-is for rail sizes" do
    assert Size.resolve_rail("20rem", "--fl-shell-sidebar-size") ==
             {nil, "--fl-shell-sidebar-size: 20rem"}

    assert Size.resolve_rail("min(20rem, 30vw)", "--fl-shell-sidebar-size") ==
             {nil, "--fl-shell-sidebar-size: min(20rem, 30vw)"}
  end

  test "resolves a breakpoint map into base and override declarations" do
    assert Size.resolve_rail(%{base: "md", lg: "20rem"}, "--fl-shell-sidebar-size") ==
             {"md", "--fl-shell-sidebar-size-lg: 20rem"}

    assert Size.resolve_rail(%{base: 320, xl: 400}, "--fl-shell-aside-size") ==
             {nil, "--fl-shell-aside-size: 20rem; --fl-shell-aside-size-xl: 25rem"}
  end

  test "keeps a caller style after the generated declaration" do
    assert Size.put_style(%{}, "--fl-icon-size: 2.5rem") == %{
             style: "--fl-icon-size: 2.5rem"
           }

    assert Size.put_style(%{style: "opacity: 0.5"}, "--fl-icon-size: 2.5rem") == %{
             style: "--fl-icon-size: 2.5rem; opacity: 0.5"
           }

    assert Size.put_style(%{}, nil) == %{}
  end
end
