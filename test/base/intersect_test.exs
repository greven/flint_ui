defmodule FlintUI.Base.IntersectTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.intersect id="observer">
        <span data-test="content">Observed</span>
      </.intersect>
      """
    end

    def with_options(assigns) do
      ~H"""
      <.intersect
        id="observer"
        threshold="0 0.5 1"
        root="timeline"
        root_margin="400px 0px"
        once
        on_intersect="item_seen"
      >
        Content
      </.intersect>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.intersect id="observer" disabled>Content</.intersect>
      """
    end

    def as_li(assigns) do
      ~H"""
      <.intersect id="observer" as="li">Item</.intersect>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="intersect"])

  test "renders the observed element with the hook and default options" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @selector) == 1
    assert TestDOM.attr(document, @selector, "id") == "observer"
    assert TestDOM.attr(document, @selector, "phx-hook") == "FlintUI.Intersect"
    assert TestDOM.attr(document, @selector, "data-part") == "root"
    assert TestDOM.attr(document, @selector, "data-threshold") == "0"
    assert TestDOM.attr(document, @selector, "data-root-margin") == "0px"

    assert TestDOM.attr(document, @selector, "data-root") == nil
    assert TestDOM.attr(document, @selector, "data-once") == nil
    assert TestDOM.attr(document, @selector, "data-on-intersect") == nil
    assert TestDOM.attr(document, @selector, "data-disabled") == nil

    assert TestDOM.text(document, ~s([data-test="content"])) == "Observed"
  end

  test "maps the observation options onto data hooks" do
    document = render(&TestComponent.with_options/1)

    assert TestDOM.attr(document, @selector, "data-threshold") == "0 0.5 1"
    assert TestDOM.attr(document, @selector, "data-root") == "timeline"
    assert TestDOM.attr(document, @selector, "data-root-margin") == "400px 0px"
    assert TestDOM.attr(document, @selector, "data-once") == ""
    assert TestDOM.attr(document, @selector, "data-on-intersect") == "item_seen"
  end

  test "disabled renders the element without the hook" do
    document = render(&TestComponent.disabled/1)

    assert TestDOM.attr(document, @selector, "data-disabled") == ""
    assert TestDOM.attr(document, @selector, "phx-hook") == nil
  end

  test "renders the requested tag through as" do
    document = render(&TestComponent.as_li/1)

    root = TestDOM.query(document, @selector)
    assert LazyHTML.tag(root) == ["li"]
  end
end
