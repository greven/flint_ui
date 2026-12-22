defmodule FlintUI.Base.NavlistItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def link(assigns) do
      ~H"""
      <.navlist_item navigate="/docs">Overview</.navlist_item>
      """
    end

    def plain(assigns) do
      ~H"""
      <.navlist_item>Soon</.navlist_item>
      """
    end

    def active(assigns) do
      ~H"""
      <.navlist_item navigate="/docs" active>Overview</.navlist_item>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.navlist_item navigate="/docs" disabled>Overview</.navlist_item>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "a destination renders a link inside a list item" do
    document = render(&TestComponent.link/1)
    root = ~s([data-element="navlist_item"])
    content = ~s([data-element="navlist_item"] [data-part="content"])

    assert TestDOM.attr(document, root, "data-part") == "item"
    assert TestDOM.attr(document, content, "href") == "/docs"
    assert TestDOM.text(document, content) == "Overview"
  end

  test "plain text renders a non-link container" do
    document = render(&TestComponent.plain/1)
    content = ~s([data-element="navlist_item"] [data-part="content"])

    assert TestDOM.attr(document, content, "href") == nil
    assert TestDOM.text(document, content) == "Soon"
  end

  test "the active item marks its content with aria-current" do
    document = render(&TestComponent.active/1)
    root = ~s([data-element="navlist_item"])
    content = ~s([data-element="navlist_item"] [data-part="content"])

    assert TestDOM.attr(document, root, "data-active") == ""
    assert TestDOM.attr(document, content, "aria-current") == "page"
  end

  test "a disabled item renders non-focusable text and drops its destination" do
    document = render(&TestComponent.disabled/1)
    root = ~s([data-element="navlist_item"])
    content = ~s([data-element="navlist_item"] [data-part="content"])

    assert TestDOM.attr(document, root, "data-disabled") == ""
    assert TestDOM.attr(document, content, "href") == nil
    assert TestDOM.attr(document, content, "aria-disabled") == "true"
  end
end
