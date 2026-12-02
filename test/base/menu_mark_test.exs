defmodule FlintUI.Base.MenuMarkTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def plain(assigns) do
      ~H"""
      <.menu_mark id="mark" data-role="test" />
      """
    end

    def custom_part(assigns) do
      ~H"""
      <FlintUI.menu_mark data-part="toggle-icon" data-default="" aria-hidden="true" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="menu_mark"]))
  defp bars(document), do: LazyHTML.query(root(document), ~s([data-part="bar"]))
  defp attr(document, name), do: root(document) |> LazyHTML.attribute(name)

  test "renders a decorative mark with three bars on the 16x12 grid" do
    document = render(&TestComponent.plain/1)
    svg = LazyHTML.query(root(document), "svg")

    assert LazyHTML.tag(root(document)) == ["span"]
    assert attr(document, "data-element") == ["menu_mark"]
    assert attr(document, "data-part") == ["root"]
    assert attr(document, "aria-hidden") == ["true"]
    assert LazyHTML.attribute(svg, "viewBox") == ["0 0 16 12"]
    assert LazyHTML.attribute(svg, "width") == ["16"]
    assert LazyHTML.attribute(svg, "height") == ["12"]
  end

  test "gives all three bars the same height" do
    document = render(&TestComponent.plain/1)
    bars = bars(document)

    assert LazyHTML.attribute(bars, "height") |> length() == 3
    assert LazyHTML.attribute(bars, "height") == ["2", "2", "2"]
    assert LazyHTML.attribute(bars, "y") == ["0", "5", "10"]
    assert LazyHTML.attribute(bars, "width") == ["16", "16", "16"]
    assert LazyHTML.attribute(bars, "rx") == ["1", "1", "1"]
  end

  test "forwards global attributes and lets a composing component set the part" do
    document = render(&TestComponent.plain/1)
    assert attr(document, "id") == ["mark"]
    assert attr(document, "data-role") == ["test"]

    composed = render(&TestComponent.custom_part/1)
    composed_root = root(composed)

    assert LazyHTML.attribute(composed_root, "data-element") == ["menu_mark"]
    assert LazyHTML.attribute(composed_root, "data-part") == ["toggle-icon"]
    assert LazyHTML.attribute(composed_root, "data-default") == [""]
    assert LazyHTML.attribute(composed_root, "aria-hidden") == ["true"]
  end

  describe "metadata" do
    test "declares a documented contract" do
      assert %FlintUI.Meta{name: :menu_mark, type: :element, status: :draft} =
               FlintUI.Base.MenuMark.meta()

      parts = FlintUI.Base.MenuMark.parts_attrs()

      assert Enum.any?(parts[:root], &(&1.name == "[data-element]"))
      assert Enum.any?(parts[:root], &(&1.name == "[data-part]"))
      assert Enum.any?(parts[:root], &(&1.name == "aria-hidden"))
      assert Enum.any?(parts[:bar], &(&1.name == "[data-part]"))
      assert Enum.any?(parts[:bar], &(&1.name == "height"))
    end
  end
end
