defmodule FlintUI.Base.IntersectTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  @selector ~s([data-element="intersect"])

  defmodule TestComponent do
    use FlintUI

    def example(assigns) do
      ~H"""
      <.intersect
        id={@id}
        as={@as}
        threshold={@threshold}
        root={@root}
        root_margin={@root_margin}
        once={@once}
        intersect_event={@intersect_event}
        disabled={@disabled}
        class={@class}
        data-role="test"
      >
        <span data-testid="content">Observed</span>
      </.intersect>
      """
    end

    def sentinel(assigns) do
      ~H"""
      <.intersect id="sentinel" intersect_event="load_more" />
      """
    end

    def viewport(assigns) do
      ~H"""
      <.intersect id="observer" phx-viewport-bottom="load_more" />
      """
    end
  end

  @defaults %{
    id: "observer",
    as: "div",
    threshold: "0",
    root: nil,
    root_margin: "0px",
    once: false,
    intersect_event: nil,
    disabled: false,
    class: nil
  }

  defp render(overrides \\ %{}) do
    render_component(&TestComponent.example/1, Map.merge(@defaults, Map.new(overrides)))
    |> TestDOM.parse()
  end

  defp root(document), do: TestDOM.query(document, @selector)
  defp attr(document, name), do: TestDOM.attr(document, @selector, name)

  test "renders the observed element with the hook and default options" do
    document = render()

    assert LazyHTML.tag(root(document)) == ["div"]
    assert attr(document, "id") == "observer"
    assert attr(document, "phx-hook") == "FlintUI.Intersect"
    assert attr(document, "data-element") == "intersect"
    assert attr(document, "data-part") == "root"
    assert attr(document, "data-threshold") == "0"
    assert attr(document, "data-root-margin") == "0px"

    refute attr(document, "data-root")
    refute attr(document, "data-once")
    refute attr(document, "data-intersect-event")
    refute attr(document, "data-disabled")
    refute attr(document, "data-enhanced")
    refute attr(document, "data-intersecting")
    refute attr(document, "data-intersected")
  end

  test "renders the requested tag and its content" do
    document = render(as: "li")

    assert LazyHTML.tag(root(document)) == ["li"]
    assert TestDOM.text(document, "[data-testid='content']") == "Observed"
  end

  test "maps the observation options onto data hooks" do
    document =
      render(
        threshold: "0 0.5 1",
        root: "timeline",
        root_margin: "400px 0px",
        once: true,
        intersect_event: "item_seen"
      )

    assert attr(document, "data-threshold") == "0 0.5 1"
    assert attr(document, "data-root") == "timeline"
    assert attr(document, "data-root-margin") == "400px 0px"
    assert attr(document, "data-once") == ""
    assert attr(document, "data-intersect-event") == "item_seen"
  end

  test "disabled renders the element without the hook" do
    document = render(disabled: true)

    assert attr(document, "data-disabled") == ""
    refute attr(document, "phx-hook")
  end

  test "forwards global attributes and classes" do
    document = render(class: "fl-block")

    assert TestDOM.classes(document, @selector) == ["fl-block"]
    assert attr(document, "data-role") == "test"
  end

  test "renders an empty sentinel when no content is given" do
    document =
      render_component(&TestComponent.sentinel/1, %{})
      |> TestDOM.parse()

    assert TestDOM.text(document, @selector) == ""
    assert TestDOM.empty?(document, "#{@selector} *")
    assert attr(document, "data-intersect-event") == "load_more"
  end

  test "rejects a viewport binding on the observer root" do
    assert_raise ArgumentError, ~r/cannot be passed/, fn ->
      render_component(&TestComponent.viewport/1, %{})
    end
  end
end
