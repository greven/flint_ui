defmodule FlintUI.Base.CloseButtonTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def defaults(assigns) do
      ~H"""
      <.close_button id="dismiss" phx-click="close" data-role="test" />
      """
    end

    def labelled(assigns) do
      ~H"""
      <.close_button label="Close settings" class="custom" />
      """
    end

    def custom_content(assigns) do
      ~H"""
      <.close_button label="Dismiss">
        <span id="custom-close">x</span>
      </.close_button>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="close_button"]))
  defp icon(document), do: LazyHTML.query(root(document), ~s([data-part="close-icon"]))
  defp attr(document, name), do: root(document) |> LazyHTML.attribute(name)

  test "renders a native button with an explicit accessible name" do
    document = render(&TestComponent.defaults/1)

    assert LazyHTML.tag(root(document)) == ["button"]
    assert attr(document, "type") == ["button"]
    assert attr(document, "data-part") == ["root"]
    assert attr(document, "aria-label") == ["Close"]
  end

  test "falls back to a decorative glyph when the slot is empty" do
    document = render(&TestComponent.defaults/1)

    assert icon(document) |> LazyHTML.text() |> String.trim() == "×"
    assert LazyHTML.attribute(icon(document), "aria-hidden") == ["true"]
  end

  test "forwards global attributes and the custom label" do
    document = render(&TestComponent.labelled/1)

    assert attr(document, "aria-label") == ["Close settings"]
    assert attr(document, "class") == ["custom"]
  end

  test "renders slot content instead of the fallback glyph" do
    document = render(&TestComponent.custom_content/1)

    assert LazyHTML.query(root(document), "#custom-close") != []
    assert icon(document) |> LazyHTML.to_html() == ""
    assert attr(document, "aria-label") == ["Dismiss"]
  end

  describe "metadata" do
    test "declares a documented contract" do
      assert %FlintUI.Meta{name: :close_button, type: :action, status: :draft} =
               FlintUI.Base.CloseButton.meta()

      parts = FlintUI.Base.CloseButton.parts_attrs()

      assert Enum.any?(parts[:root], &(&1.name == "[data-element]"))
      assert Enum.any?(parts[:root], &(&1.name == "type"))
      assert Enum.any?(parts[:root], &(&1.name == "aria-label"))
      assert Enum.any?(parts[:close_icon], &(&1.name == "[data-part]"))
      assert Enum.any?(parts[:close_icon], &(&1.name == "aria-hidden"))
    end
  end
end
