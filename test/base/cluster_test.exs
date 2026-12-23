defmodule FlintUI.Base.ClusterTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def plain(assigns) do
      ~H"""
      <.cluster>
        <span>Design</span>
        <span>Shipped</span>
      </.cluster>
      """
    end

    def as_list(assigns) do
      ~H"""
      <.cluster as="ul" aria-label="Statuses">
        <li>Design</li>
        <li>Shipped</li>
      </.cluster>
      """
    end

    def attributed(assigns) do
      ~H"""
      <.cluster id="statuses" role="group" aria-label="Statuses" data-testid="cluster">
        <span>Design</span>
      </.cluster>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a plain div root with the cluster hooks" do
    document = render(&TestComponent.plain/1)
    root = ~s([data-element="cluster"])

    assert TestDOM.count(document, ~s(div[data-element="cluster"])) == 1
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.empty?(document, ~s(#{root}[data-list]))
    assert TestDOM.empty?(document, ~s(#{root}[role]))
  end

  test "renders the inner block" do
    document = render(&TestComponent.plain/1)

    assert TestDOM.text(document, ~s([data-element="cluster"])) =~ "Design"
    assert TestDOM.text(document, ~s([data-element="cluster"])) =~ "Shipped"
  end

  test "marks ul and ol roots with data-list" do
    document = render(&TestComponent.as_list/1)
    root = ~s([data-element="cluster"])

    assert TestDOM.count(document, ~s(ul[data-element="cluster"])) == 1
    assert TestDOM.attr(document, root, "data-list") == ""
    assert TestDOM.attr(document, root, "aria-label") == "Statuses"
  end

  test "forwards rest attributes" do
    document = render(&TestComponent.attributed/1)
    root = ~s([data-element="cluster"])

    assert TestDOM.attr(document, root, "id") == "statuses"
    assert TestDOM.attr(document, root, "role") == "group"
    assert TestDOM.attr(document, root, "aria-label") == "Statuses"
    assert TestDOM.attr(document, root, "data-testid") == "cluster"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.plain/1, []},
      {&TestComponent.as_list/1, ["aria-label"]},
      {&TestComponent.attributed/1, ["id", "role", "aria-label", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Cluster, document, ignore: ignore)
    end
  end
end
