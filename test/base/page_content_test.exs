defmodule FlintUI.Base.PageContentTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.page_content>
        <p>First</p>
        <p>Second</p>
      </.page_content>
      """
    end

    def as_main(assigns) do
      ~H"""
      <.page_content as="main" id="content" class="custom">
        <p>Body</p>
      </.page_content>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a div root with the page_content hooks" do
    document = render(&TestComponent.default/1)
    root = TestDOM.element(document, "page_content")

    assert LazyHTML.tag(root) == ["div"]
    assert TestDOM.attr(document, ~s([data-element="page_content"]), "data-part") == "root"
  end

  test "renders the inner block" do
    document = render(&TestComponent.default/1)

    assert TestDOM.text(document, ~s([data-element="page_content"])) =~ "First"
    assert TestDOM.text(document, ~s([data-element="page_content"])) =~ "Second"
  end

  test "renders the element chosen by as and forwards attributes" do
    document = render(&TestComponent.as_main/1)
    root = TestDOM.element(document, "page_content")

    assert LazyHTML.tag(root) == ["main"]
    assert TestDOM.attr(document, ~s([data-element="page_content"]), "id") == "content"
    assert TestDOM.attr(document, ~s([data-element="page_content"]), "class") == "custom"
  end

  test "adds no landmark role of its own" do
    document = render(&TestComponent.default/1)
    root_selector = ~s([data-element="page_content"])

    assert TestDOM.attr(document, root_selector, "role") == nil
    assert TestDOM.attr(document, root_selector, "aria-label") == nil
  end
end
