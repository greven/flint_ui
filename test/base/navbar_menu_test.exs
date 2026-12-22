defmodule FlintUI.Base.NavbarMenuTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def closed(assigns) do
      ~H"""
      <.navbar_menu label="Products">
        <.navbar_menu_item navigate="/products">Overview</.navbar_menu_item>
      </.navbar_menu>
      """
    end

    def open(assigns) do
      ~H"""
      <.navbar_menu id="products-menu" label="Products" open active open_on_hover position="end">
        <.navbar_menu_item navigate="/products">Overview</.navbar_menu_item>
      </.navbar_menu>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "a closed menu is a disclosure with a hidden panel" do
    document = render(&TestComponent.closed/1)
    root = ~s([data-element="navbar_menu"])
    trigger = ~s([data-element="navbar_menu"] [data-part="trigger"])
    content = ~s([data-element="navbar_menu"] [data-part="content"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-state") == "closed"
    assert TestDOM.attr(document, root, "data-position") == "center"
    assert TestDOM.attr(document, root, "data-open-on-hover") == nil

    assert TestDOM.attr(document, trigger, "type") == "button"
    assert TestDOM.attr(document, trigger, "aria-expanded") == "false"
    assert TestDOM.text(document, trigger) =~ "Products"

    assert TestDOM.attr(document, content, "hidden") == ""
    assert TestDOM.attr(document, content, "data-elevation") == ""
    assert TestDOM.count(document, ~s([data-element="navbar_menu_item"])) == 1
  end

  test "an open menu renders expanded and visible" do
    document = render(&TestComponent.open/1)
    root = ~s([data-element="navbar_menu"])
    trigger = ~s([data-element="navbar_menu"] [data-part="trigger"])
    content = ~s([data-element="navbar_menu"] [data-part="content"])

    assert TestDOM.attr(document, root, "id") == "products-menu"
    assert TestDOM.attr(document, root, "data-state") == "open"
    assert TestDOM.attr(document, root, "data-active") == ""
    assert TestDOM.attr(document, root, "data-open-on-hover") == ""
    assert TestDOM.attr(document, root, "data-position") == "end"

    assert TestDOM.attr(document, trigger, "aria-expanded") == "true"
    assert TestDOM.attr(document, content, "hidden") == nil
    assert TestDOM.attr(document, content, "data-state") == "open"
  end

  test "the trigger controls the content via aria-controls" do
    document = render(&TestComponent.closed/1)
    trigger = ~s([data-element="navbar_menu"] [data-part="trigger"])
    content = ~s([data-element="navbar_menu"] [data-part="content"])

    content_id = TestDOM.attr(document, content, "id")
    assert TestDOM.attr(document, trigger, "aria-controls") == content_id
  end
end
