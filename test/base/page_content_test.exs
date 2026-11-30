defmodule FlintUI.Base.PageContentTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def plain(assigns) do
      ~H"""
      <.page_content>
        <p>First</p>
        <p>Second</p>
      </.page_content>
      """
    end

    def region(assigns) do
      ~H"""
      <.page_content as="main" id="content" class="custom" data-testid="content">
        <p>Body</p>
      </.page_content>
      """
    end
  end

  defp render(fun, assigns \\ %{}) do
    render_component(fun, assigns) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="page_content"]))

  test "renders the page content hooks" do
    root = root(render(&TestComponent.plain/1))

    assert LazyHTML.tag(root) == ["div"]
    assert LazyHTML.attribute(root, "data-element") == ["page_content"]
    assert LazyHTML.attribute(root, "data-part") == ["root"]
  end

  test "renders the inner block" do
    document = render(&TestComponent.plain/1)

    assert root(document) |> LazyHTML.text() |> String.split() == ["First", "Second"]
  end

  test "renders the element chosen by as and forwards attributes" do
    document = render(&TestComponent.region/1)
    root = root(document)

    assert LazyHTML.tag(root) == ["main"]
    assert LazyHTML.attribute(root, "id") == ["content"]
    assert LazyHTML.attribute(root, "class") == ["custom"]
    assert LazyHTML.attribute(root, "data-testid") == ["content"]
  end

  test "adds no landmark role of its own" do
    root = root(render(&TestComponent.plain/1))

    assert LazyHTML.attribute(root, "role") == []
    assert LazyHTML.attribute(root, "aria-label") == []
    assert LazyHTML.attribute(root, "aria-labelledby") == []
  end

  test "declares its type and documented parts" do
    assert %FlintUI.Meta{name: :page_content, type: :layout, status: :draft} =
             FlintUI.Base.PageContent.meta()

    assert FlintUI.Base.PageContent.parts_attrs()[:root]
           |> Enum.any?(&(&1.name == "[data-element]" and &1.value == "page_content"))
  end
end
