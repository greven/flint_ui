defmodule FlintUI.Base.BadgeTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def plain(assigns) do
      ~H"""
      <.badge>New</.badge>
      """
    end

    def as_div(assigns) do
      ~H"""
      <.badge as="div">3</.badge>
      """
    end

    def with_href(assigns) do
      ~H"""
      <.badge href="/releases">v1.2.0</.badge>
      """
    end

    def with_navigate(assigns) do
      ~H"""
      <.badge navigate="/releases">v1.2.0</.badge>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a span root by default" do
    document = render(&TestComponent.plain/1)
    root = ~s([data-element="badge"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.text(document, root) == "New"
  end

  test "chooses the root element with the as attribute" do
    document = render(&TestComponent.as_div/1)

    assert TestDOM.count(document, ~s(div[data-element="badge"])) == 1
  end

  test "renders a link when href is given" do
    document = render(&TestComponent.with_href/1)
    root = ~s([data-element="badge"])

    assert TestDOM.count(document, ~s(a[data-element="badge"])) == 1
    assert TestDOM.attr(document, root, "href") == "/releases"
  end

  test "renders a LiveView navigate link" do
    document = render(&TestComponent.with_navigate/1)
    root = ~s([data-element="badge"])

    assert TestDOM.count(document, ~s(a[data-element="badge"])) == 1
    assert TestDOM.attr(document, root, "data-phx-link") == "redirect"
    assert TestDOM.attr(document, root, "href") == "/releases"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.plain/1, []},
      {&TestComponent.as_div/1, []},
      {&TestComponent.with_href/1, ["href"]},
      {&TestComponent.with_navigate/1, ["href", "data-phx-link", "data-phx-link-state"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Badge, document, ignore: ignore)
    end
  end
end
