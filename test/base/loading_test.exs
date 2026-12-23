defmodule FlintUI.Base.LoadingTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.loading />
      """
    end

    def labelled(assigns) do
      ~H"""
      <.loading label="Loading" />
      """
    end

    def ring_bg(assigns) do
      ~H"""
      <.loading variant="ring-bg" />
      """
    end

    def dots(assigns) do
      ~H"""
      <.loading variant="dots-fade" />
      """
    end

    def bars(assigns) do
      ~H"""
      <.loading variant="bars-scale" />
      """
    end

    def ring_dash(assigns) do
      ~H"""
      <.loading variant="ring-dash" />
      """
    end

    def dots_bounce(assigns) do
      ~H"""
      <.loading variant="dots-bounce" />
      """
    end

    def infinity(assigns) do
      ~H"""
      <.loading variant="infinity" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders an svg spinner, decorative by default" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="loading"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-variant") == "ring"
    assert TestDOM.attr(document, root, "data-loading-indicator") == ""
    assert TestDOM.attr(document, root, "aria-hidden") == "true"
    assert TestDOM.attr(document, root, "role") == nil
    assert TestDOM.attr(document, root, "aria-label") == nil
  end

  test "a label exposes the spinner as a labeled image" do
    document = render(&TestComponent.labelled/1)
    root = ~s([data-element="loading"])

    assert TestDOM.attr(document, root, "role") == "img"
    assert TestDOM.attr(document, root, "aria-label") == "Loading"
    assert TestDOM.attr(document, root, "aria-hidden") == nil
  end

  test "ring variant draws a single rotating arc" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, "circle") == 1
    assert TestDOM.count(document, ~s([data-part="arc"])) == 1
  end

  test "ring-bg adds a background track" do
    document = render(&TestComponent.ring_bg/1)

    assert TestDOM.attr(document, ~s([data-element="loading"]), "data-variant") == "ring-bg"
    assert TestDOM.count(document, "circle") == 2
    assert TestDOM.count(document, ~s([data-part="track"])) == 1
    assert TestDOM.count(document, ~s([data-part="arc"])) == 1
  end

  test "dots-fade renders three dots" do
    document = render(&TestComponent.dots/1)

    assert TestDOM.attr(document, ~s([data-element="loading"]), "data-variant") == "dots-fade"
    assert TestDOM.count(document, ~s([data-part="dot"])) == 3
  end

  test "bars-scale renders five bars" do
    document = render(&TestComponent.bars/1)

    assert TestDOM.attr(document, ~s([data-element="loading"]), "data-variant") == "bars-scale"
    assert TestDOM.count(document, ~s([data-part="bar"])) == 5
  end

  test "every rendered part attribute is declared in the schema" do
    # `class` mirrors the public prop; HEEx renders it even when empty.
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.labelled/1, ["class"]},
      {&TestComponent.ring_bg/1, ["class"]},
      {&TestComponent.dots/1, ["class"]},
      {&TestComponent.bars/1, ["class"]},
      {&TestComponent.ring_dash/1, ["class"]},
      {&TestComponent.dots_bounce/1, ["class"]},
      {&TestComponent.infinity/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Loading, document, ignore: ignore)
    end
  end
end
