defmodule FlintUI.Base.IntersectTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.with_options/1, []},
      {&TestComponent.disabled/1, []},
      {&TestComponent.as_li/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Intersect, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    intersect = FlintUI.Base.Intersect

    # The intersection states are published by the client hook, so no
    # server-rendered scenario matches them.
    for fun <- [
          &TestComponent.default/1,
          &TestComponent.with_options/1,
          &TestComponent.disabled/1
        ] do
      document = render(fun)

      for name <- ~w(enhanced intersecting intersected) do
        PartsContract.assert_state(intersect, document, name, false)
      end
    end
  end
end
