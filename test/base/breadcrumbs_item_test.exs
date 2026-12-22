defmodule FlintUI.Base.BreadcrumbsItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def link(assigns) do
      ~H"""
      <.breadcrumbs_item navigate="/">Home</.breadcrumbs_item>
      """
    end

    def current(assigns) do
      ~H"""
      <.breadcrumbs_item current>Post</.breadcrumbs_item>
      """
    end

    def current_link(assigns) do
      ~H"""
      <.breadcrumbs_item href="/post" current>Post</.breadcrumbs_item>
      """
    end

    def plain(assigns) do
      ~H"""
      <.breadcrumbs_item>Section</.breadcrumbs_item>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a list item with a separator and link content" do
    document = render(&TestComponent.link/1)
    root = ~s([data-element="breadcrumbs_item"])

    assert TestDOM.attr(document, root, "data-part") == "item"
    assert TestDOM.count(document, ~s(#{root} > [data-part="separator"])) == 1
    assert TestDOM.attr(document, ~s([data-part="separator"]), "aria-hidden") == "true"
    assert TestDOM.count(document, ~s(a[data-part="content"])) == 1
    assert TestDOM.attr(document, ~s([data-part="content"]), "href") == "/"
  end

  test "current marks the item and sets aria-current on the content" do
    document = render(&TestComponent.current/1)
    root = ~s([data-element="breadcrumbs_item"])

    assert TestDOM.attr(document, root, "data-current") == ""
    assert TestDOM.attr(document, ~s([data-part="content"]), "aria-current") == "page"
    assert TestDOM.text(document, ~s([data-part="content"])) == "Post"
  end

  test "a current link keeps link semantics and adds aria-current" do
    document = render(&TestComponent.current_link/1)
    content = ~s([data-part="content"])

    assert TestDOM.count(document, ~s(a[data-part="content"])) == 1
    assert TestDOM.attr(document, content, "href") == "/post"
    assert TestDOM.attr(document, content, "aria-current") == "page"
  end

  test "a non-current item has no data-current or aria-current" do
    document = render(&TestComponent.plain/1)
    root = ~s([data-element="breadcrumbs_item"])

    assert TestDOM.empty?(document, ~s(#{root}[data-current]))
    assert TestDOM.empty?(document, ~s([data-part="content"][aria-current]))
  end
end
