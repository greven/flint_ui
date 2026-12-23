defmodule FlintUI.Base.ItemGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.item_group id="settings">
        <.item>
          <:title>Profile</:title>
        </.item>
        <.item>
          <:title>Security</:title>
        </.item>
      </.item_group>
      """
    end

    def as_list(assigns) do
      ~H"""
      <.item_group as="ul" aria-label="Settings">
        <.item as="li">
          <:title>Profile</:title>
        </.item>
      </.item_group>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.item_group label="Account settings">
        <.item>
          <:title>Profile</:title>
        </.item>
      </.item_group>
      """
    end

    def toolbar(assigns) do
      ~H"""
      <.item_group role="toolbar" label="Account settings">
        <.item>
          <:title>Profile</:title>
        </.item>
      </.item_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="item_group"])

  test "renders a structural container with the item group hooks" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @selector) == 1
    assert TestDOM.attr(document, @selector, "data-part") == "root"
    assert TestDOM.attr(document, @selector, "id") == "settings"
    assert TestDOM.count(document, ~s(#{@selector} [data-element="item"])) == 2
  end

  test "renders a semantic list with as and aria-label" do
    document = render(&TestComponent.as_list/1)

    root = TestDOM.query(document, @selector)
    assert LazyHTML.tag(root) == ["ul"]
    assert TestDOM.attr(document, @selector, "aria-label") == "Settings"
    assert TestDOM.count(document, ~s(#{@selector} li)) == 1
  end

  test "is a plain container with no role by default" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, @selector, "role") == nil
    assert TestDOM.attr(document, @selector, "aria-label") == nil
  end

  test "a label exposes a named group" do
    document = render(&TestComponent.labelled/1)

    assert TestDOM.attr(document, @selector, "role") == "group"
    assert TestDOM.attr(document, @selector, "aria-label") == "Account settings"
  end

  test "an explicit role wins over the labelled default" do
    document = render(&TestComponent.toolbar/1)

    assert TestDOM.attr(document, @selector, "role") == "toolbar"
    assert TestDOM.attr(document, @selector, "aria-label") == "Account settings"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, ["id"]},
      {&TestComponent.as_list/1, ["aria-label"]},
      {&TestComponent.labelled/1, []},
      {&TestComponent.toolbar/1, ["role"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.ItemGroup, document, ignore: ignore)
    end
  end
end
