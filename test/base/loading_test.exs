defmodule FlintUI.Base.LoadingTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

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
end
