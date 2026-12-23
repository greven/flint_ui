defmodule FlintUI.Base.ScrollAreaTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def with_rest(assigns) do
      ~H"""
      <.scroll_area id="activity" class="feed" data-testid="scroll">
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

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.labelled/1, []},
      {&TestComponent.not_focusable/1, []},
      {&TestComponent.configured/1, []},
      {&TestComponent.with_rest/1, ["class", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.ScrollArea, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    # Every state is published by the FlintUI.ScrollArea hook, so none are
    # present in server-rendered scenarios.
    scroll_area = FlintUI.Base.ScrollArea

    for fun <- [&TestComponent.default/1, &TestComponent.configured/1] do
      document = render(fun)

      for name <- ~w(enhanced visible overflow-x overflow-y overflow-start overflow-end stuck) do
        PartsContract.assert_state(scroll_area, document, name, false)
      end
    end
  end
end
