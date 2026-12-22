defmodule FlintUI.Base.NavlistTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.navlist>
        <.navlist_item navigate="/docs">Overview</.navlist_item>
        <.navlist_item navigate="/docs/install">Install</.navlist_item>
      </.navlist>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.navlist label="Docs">
        <.navlist_item navigate="/docs">Overview</.navlist_item>
      </.navlist>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a labelled navigation landmark around an unordered list" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="navlist"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "aria-label") == "Navigation"
    assert TestDOM.count(document, ~s([data-element="navlist"] [data-part="list"])) == 1
    assert TestDOM.count(document, ~s([data-element="navlist_item"])) == 2
  end

  test "the label names the navigation landmark" do
    document = render(&TestComponent.labelled/1)

    assert TestDOM.attr(document, ~s([data-element="navlist"]), "aria-label") == "Docs"
  end
end
