defmodule FlintUI.Base.TimelineItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.timeline_item>
        <:title>Project kickoff</:title>
      </.timeline_item>
      """
    end

    def full(assigns) do
      ~H"""
      <.timeline_item state="completed" datetime="2025-03-15">
        <:opposite><span data-test="opposite">Mar 15</span></:opposite>
        <:time>Mar 15</:time>
        <:title>Project kickoff</:title>
        <:description>Set the milestones.</:description>
        <p data-test="body">Extra body content</p>
      </.timeline_item>
      """
    end

    def custom_marker(assigns) do
      ~H"""
      <.timeline_item state="current">
        <:marker><span data-test="custom-marker">*</span></:marker>
        <:title>In progress</:title>
      </.timeline_item>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a list item with the decorative rail by default" do
    document = render(&TestComponent.default/1)

    root = ~s([data-element="timeline_item"])
    assert TestDOM.count(document, root) == 1
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-state") == nil

    root_nodes = TestDOM.query(document, root)
    assert LazyHTML.tag(root_nodes) == ["li"]

    # Default marker dot is decorative, connectors are hidden.
    assert TestDOM.attr(document, ~s([data-part="marker"]), "aria-hidden") == "true"
    assert TestDOM.attr(document, ~s([data-part="marker"]), "data-filled") == nil
    assert TestDOM.count(document, ~s([data-part="connector"])) == 2

    assert TestDOM.attr(
             document,
             ~s([data-part="connector"][data-connector="start"]),
             "aria-hidden"
           ) == "true"

    assert TestDOM.attr(
             document,
             ~s([data-part="connector"][data-connector="end"]),
             "aria-hidden"
           ) == "true"

    assert TestDOM.text(document, ~s([data-part="title"])) == "Project kickoff"
    assert TestDOM.empty?(document, ~s([data-part="opposite"]))
    assert TestDOM.empty?(document, ~s([data-part="description"]))
  end

  test "renders every slot and maps state to a data hook" do
    document = render(&TestComponent.full/1)

    root = ~s([data-element="timeline_item"])
    assert TestDOM.attr(document, root, "data-state") == "completed"

    assert TestDOM.count(document, ~s([data-part="opposite"] [data-test="opposite"])) == 1
    assert TestDOM.text(document, ~s([data-part="title"])) == "Project kickoff"
    assert TestDOM.text(document, ~s([data-part="description"])) == "Set the milestones."
    assert TestDOM.count(document, ~s([data-part="body"] [data-test="body"])) == 1

    # With datetime set, the time slot renders a native <time> element.
    time = TestDOM.query(document, ~s([data-part="time"]))
    assert LazyHTML.tag(time) == ["time"]
    assert TestDOM.attr(document, ~s([data-part="time"]), "datetime") == "2025-03-15"
  end

  test "a custom marker is filled and keeps its semantics" do
    document = render(&TestComponent.custom_marker/1)

    marker = ~s([data-part="marker"])
    assert TestDOM.attr(document, marker, "data-filled") == ""
    assert TestDOM.attr(document, marker, "aria-hidden") == nil
    assert TestDOM.count(document, ~s(#{marker} [data-test="custom-marker"])) == 1
    assert TestDOM.attr(document, ~s([data-element="timeline_item"]), "data-state") == "current"
  end
end
