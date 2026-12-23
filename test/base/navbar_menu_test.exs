defmodule FlintUI.Base.NavbarMenuTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def plain_items(assigns) do
      ~H"""
      <.navbar_menu id="products-menu" label="Products">
        <.navbar_menu_item>Overview</.navbar_menu_item>
        <.navbar_menu_item>Pricing</.navbar_menu_item>
      </.navbar_menu>
      """
    end

    def custom_indicator(assigns) do
      ~H"""
      <.navbar_menu id="products-menu" label="Products">
        <:indicator class="spin" data-test="ind"><span>+</span></:indicator>
        <.navbar_menu_item>Overview</.navbar_menu_item>
      </.navbar_menu>
      """
    end

    def with_slots(assigns) do
      ~H"""
      <.navbar_menu id="products-menu" label="Products">
        <:leading><span data-test="leading">L</span></:leading>
        <:trailing><span data-test="trailing">T</span></:trailing>
        <.navbar_menu_item>Overview</.navbar_menu_item>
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

  test "every rendered part attribute is declared in the schema" do
    # Linked menu items nest their own content part inside the menu root, so
    # their destination attrs (mirroring the navigate prop) are ignored here.
    link_ignores = ["href", "data-phx-link", "data-phx-link-state"]

    scenarios = [
      {&TestComponent.closed/1, link_ignores},
      {&TestComponent.open/1, link_ignores},
      {&TestComponent.plain_items/1, []},
      {&TestComponent.custom_indicator/1, ["class", "data-test"]},
      {&TestComponent.with_slots/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.NavbarMenu, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    menu = FlintUI.Base.NavbarMenu

    closed = render(&TestComponent.closed/1)
    PartsContract.assert_state(menu, closed, "closed")
    PartsContract.assert_state(menu, closed, "open", false)
    PartsContract.assert_state(menu, closed, "active", false)

    open = render(&TestComponent.open/1)
    PartsContract.assert_state(menu, open, "open")
    PartsContract.assert_state(menu, open, "closed", false)
    PartsContract.assert_state(menu, open, "active")
  end
end
