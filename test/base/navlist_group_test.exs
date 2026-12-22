defmodule FlintUI.Base.NavlistGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def collapsible(assigns) do
      ~H"""
      <.navlist_group label="Guides">
        <.navlist_item navigate="/guides">Theming</.navlist_item>
      </.navlist_group>
      """
    end

    def open(assigns) do
      ~H"""
      <.navlist_group id="guides-group" label="Guides" open>
        <.navlist_item navigate="/guides">Theming</.navlist_item>
      </.navlist_group>
      """
    end

    def static(assigns) do
      ~H"""
      <.navlist_group label="Overview" collapsible={false}>
        <:action><button type="button">Add</button></:action>
        <.navlist_item navigate="/docs">Introduction</.navlist_item>
      </.navlist_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "a collapsible group renders a button header and a hidden nested list" do
    document = render(&TestComponent.collapsible/1)
    root = ~s([data-element="navlist_group"])
    trigger = ~s([data-element="navlist_group"] [data-part="trigger"])
    content = ~s([data-element="navlist_group"] [data-part="content"])

    assert TestDOM.attr(document, root, "data-part") == "group"
    assert TestDOM.attr(document, root, "data-collapsible") == ""
    assert TestDOM.attr(document, root, "data-state") == "closed"

    assert TestDOM.attr(document, trigger, "type") == "button"
    assert TestDOM.attr(document, trigger, "aria-expanded") == "false"
    assert TestDOM.text(document, trigger) =~ "Guides"

    assert TestDOM.attr(document, content, "hidden") == ""
    assert TestDOM.count(document, ~s([data-element="navlist_item"])) == 1
  end

  test "an open group renders expanded and visible" do
    document = render(&TestComponent.open/1)
    root = ~s([data-element="navlist_group"])
    trigger = ~s([data-element="navlist_group"] [data-part="trigger"])
    content = ~s([data-element="navlist_group"] [data-part="content"])

    assert TestDOM.attr(document, root, "id") == "guides-group"
    assert TestDOM.attr(document, root, "data-state") == "open"
    assert TestDOM.attr(document, trigger, "aria-expanded") == "true"
    assert TestDOM.attr(document, content, "hidden") == nil
    assert TestDOM.attr(document, content, "data-state") == "open"
  end

  test "a static group renders a non-interactive header and visible content" do
    document = render(&TestComponent.static/1)
    root = ~s([data-element="navlist_group"])
    header = ~s([data-element="navlist_group"] [data-part="header"])
    content = ~s([data-element="navlist_group"] [data-part="content"])

    assert TestDOM.attr(document, root, "data-static") == ""
    assert TestDOM.attr(document, root, "data-collapsible") == nil
    assert TestDOM.attr(document, root, "data-state") == nil

    assert TestDOM.attr(document, header, "aria-expanded") == nil
    assert TestDOM.attr(document, content, "hidden") == nil
    assert TestDOM.text(document, ~s([data-part="action"])) == "Add"
  end
end
