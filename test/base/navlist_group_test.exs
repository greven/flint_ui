defmodule FlintUI.Base.NavlistGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def custom_indicator(assigns) do
      ~H"""
      <.navlist_group label="Guides">
        <:indicator class="ind"><span data-test="custom-indicator">v</span></:indicator>
        <.navlist_item navigate="/guides">Theming</.navlist_item>
      </.navlist_group>
      """
    end

    def with_leading_trailing(assigns) do
      ~H"""
      <.navlist_group label="Guides">
        <:leading><span data-test="leading">L</span></:leading>
        <:trailing><span data-test="trailing">T</span></:trailing>
        <.navlist_item navigate="/guides">Theming</.navlist_item>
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

  test "every rendered part attribute is declared in the schema" do
    # Nested navlist_item children reuse the `content` part name; their link
    # attributes are declared in FlintUI.Base.NavlistItem's schema. The action
    # region renders class="" when the slot carries no class.
    item_link_attrs = ~w(href data-phx-link data-phx-link-state)

    scenarios = [
      {&TestComponent.collapsible/1, item_link_attrs},
      {&TestComponent.open/1, item_link_attrs},
      {&TestComponent.static/1, item_link_attrs ++ ["class"]},
      {&TestComponent.custom_indicator/1, item_link_attrs ++ ["class"]},
      {&TestComponent.with_leading_trailing/1, item_link_attrs}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.NavlistGroup, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    group = FlintUI.Base.NavlistGroup

    collapsible = render(&TestComponent.collapsible/1)
    PartsContract.assert_state(group, collapsible, "closed")
    PartsContract.assert_state(group, collapsible, "open", false)

    open = render(&TestComponent.open/1)
    PartsContract.assert_state(group, open, "open")
    PartsContract.assert_state(group, open, "closed", false)

    static = render(&TestComponent.static/1)
    PartsContract.assert_state(group, static, "open", false)
    PartsContract.assert_state(group, static, "closed", false)
  end
end
