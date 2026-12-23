defmodule FlintUI.Base.IndicatorTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def with_label(assigns) do
      ~H"""
      <.indicator label="3">
        <button id="anchor">Inbox</button>
      </.indicator>
      """
    end

    def dot(assigns) do
      ~H"""
      <.indicator>
        <button id="anchor">Inbox</button>
      </.indicator>
      """
    end

    def labelled_badge(assigns) do
      ~H"""
      <.indicator label="3" badge_label="3 unread messages">
        <button id="anchor">Inbox</button>
      </.indicator>
      """
    end

    def status_badge(assigns) do
      ~H"""
      <.indicator label="3" badge_label="3 unread messages" status>
        <button id="anchor">Inbox</button>
      </.indicator>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="indicator"])
  @badge ~s([data-part="badge"] [data-element="badge"])

  test "renders the anchor and a nested badge with the label" do
    document = render(&TestComponent.with_label/1)

    assert TestDOM.count(document, @selector) == 1
    assert TestDOM.attr(document, @selector, "data-part") == "root"
    assert TestDOM.count(document, "#anchor") == 1

    assert TestDOM.count(document, @badge) == 1
    assert TestDOM.attr(document, @badge, "data-part") == "root"
    assert TestDOM.text(document, @badge) == "3"
  end

  test "the badge is decorative by default" do
    document = render(&TestComponent.with_label/1)

    assert TestDOM.attr(document, @badge, "aria-hidden") == "true"
    assert TestDOM.attr(document, @badge, "role") == nil
    assert TestDOM.attr(document, @badge, "aria-label") == nil
  end

  test "renders a dot when label is omitted" do
    document = render(&TestComponent.dot/1)

    assert TestDOM.text(document, @badge) == ""
    assert TestDOM.attr(document, @badge, "data-dot") == ""
    assert TestDOM.attr(document, @badge, "aria-hidden") == "true"
  end

  test "a badge_label exposes the badge as an image" do
    document = render(&TestComponent.labelled_badge/1)

    assert TestDOM.attr(document, @badge, "role") == "img"
    assert TestDOM.attr(document, @badge, "aria-label") == "3 unread messages"
    assert TestDOM.attr(document, @badge, "aria-hidden") == nil
  end

  test "status exposes the badge as a live region" do
    document = render(&TestComponent.status_badge/1)

    assert TestDOM.attr(document, @badge, "role") == "status"
    assert TestDOM.attr(document, @badge, "aria-label") == "3 unread messages"
    assert TestDOM.attr(document, @badge, "aria-hidden") == nil
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.with_label/1, []},
      {&TestComponent.dot/1, []},
      {&TestComponent.labelled_badge/1, []},
      {&TestComponent.status_badge/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Indicator, document, ignore: ignore)
    end
  end
end
