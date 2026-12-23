defmodule FlintUI.Base.TimelineTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.timeline>
        <.timeline_item>
          <:title>Order placed</:title>
        </.timeline_item>
        <.timeline_item>
          <:title>Order shipped</:title>
        </.timeline_item>
      </.timeline>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.timeline
        label="Order history"
        orientation="horizontal"
        marker_placement="alternate"
        marker_alignment="center"
        content_alignment="end"
      >
        <.timeline_item>
          <:title>Order placed</:title>
        </.timeline_item>
      </.timeline>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders an ordered list with the timeline hooks" do
    document = render(&TestComponent.default/1)

    root = ~s([data-element="timeline"])
    assert TestDOM.count(document, root) == 1
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-orientation") == "vertical"
    assert TestDOM.attr(document, root, "data-marker-placement") == "start"
    assert TestDOM.attr(document, root, "data-marker-alignment") == "start"
    assert TestDOM.attr(document, root, "data-content-alignment") == "start"
    assert TestDOM.attr(document, root, "aria-label") == nil

    root_nodes = TestDOM.query(document, root)
    assert LazyHTML.tag(root_nodes) == ["ol"]
  end

  test "renders the items inside the list" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, ~s([data-element="timeline"] > [data-element="timeline_item"])) ==
             2
  end

  test "maps layout props to data hooks and sets the accessible name" do
    document = render(&TestComponent.labelled/1)

    root = ~s([data-element="timeline"])
    assert TestDOM.attr(document, root, "data-orientation") == "horizontal"
    assert TestDOM.attr(document, root, "data-marker-placement") == "alternate"
    assert TestDOM.attr(document, root, "data-marker-alignment") == "center"
    assert TestDOM.attr(document, root, "data-content-alignment") == "end"
    assert TestDOM.attr(document, root, "aria-label") == "Order history"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.labelled/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Timeline, document, ignore: ignore)
    end
  end
end
