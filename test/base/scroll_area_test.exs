defmodule FlintUI.Base.ScrollAreaTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.scroll_area id="activity">
        <p>Content</p>
      </.scroll_area>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.scroll_area id="activity" aria_label="Activity feed">
        <p>Content</p>
      </.scroll_area>
      """
    end

    def not_focusable(assigns) do
      ~H"""
      <.scroll_area id="activity" focusable={false}>
        <p>Content</p>
      </.scroll_area>
      """
    end

    def configured(assigns) do
      ~H"""
      <.scroll_area
        id="activity"
        orientation="both"
        visibility="always"
        scroll_hide_delay={250}
        stick_to_end
      >
        <p>Content</p>
      </.scroll_area>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the root with the scroll area hook and data attributes" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="scroll_area"])

    assert TestDOM.attr(document, root, "id") == "activity"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.ScrollArea"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-orientation") == "vertical"
    assert TestDOM.attr(document, root, "data-visibility") == "hover"
    assert TestDOM.attr(document, root, "data-scroll-hide-delay") == "800"
    assert TestDOM.attr(document, root, "data-stick-to-end") == nil
  end

  test "renders the viewport, content, and decorative scrollbars" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, ~s([data-part="viewport"]), "tabindex") == "0"
    assert TestDOM.text(document, ~s([data-part="content"])) =~ "Content"

    assert TestDOM.count(document, ~s([data-part="scrollbar"][data-orientation="vertical"])) == 1

    assert TestDOM.count(document, ~s([data-part="scrollbar"][data-orientation="horizontal"])) ==
             1

    assert TestDOM.attr(document, ~s([data-part="scrollbar"]), "aria-hidden") == "true"
    assert TestDOM.count(document, ~s([data-part="thumb"])) == 2
    assert TestDOM.attr(document, ~s([data-part="corner"]), "aria-hidden") == "true"
  end

  test "exposes a named region only when aria_label is set" do
    document = render(&TestComponent.default/1)
    viewport = ~s([data-part="viewport"])

    assert TestDOM.attr(document, viewport, "role") == nil
    assert TestDOM.attr(document, viewport, "aria-label") == nil

    document = render(&TestComponent.labelled/1)
    assert TestDOM.attr(document, viewport, "role") == "region"
    assert TestDOM.attr(document, viewport, "aria-label") == "Activity feed"
  end

  test "can opt out of the keyboard tab stop" do
    document = render(&TestComponent.not_focusable/1)

    assert TestDOM.attr(document, ~s([data-part="viewport"]), "tabindex") == nil
  end

  test "maps orientation, visibility, delay, and stick-to-end props" do
    document = render(&TestComponent.configured/1)
    root = ~s([data-element="scroll_area"])

    assert TestDOM.attr(document, root, "data-orientation") == "both"
    assert TestDOM.attr(document, root, "data-visibility") == "always"
    assert TestDOM.attr(document, root, "data-scroll-hide-delay") == "250"
    assert TestDOM.attr(document, root, "data-stick-to-end") == ""
  end
end
