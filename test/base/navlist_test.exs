defmodule FlintUI.Base.NavlistTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def with_rest(assigns) do
      ~H"""
      <.navlist class="side-nav" data-testid="nav">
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

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.labelled/1, []},
      {&TestComponent.with_rest/1, ["class", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Navlist, document, ignore: ignore)
    end
  end
end
