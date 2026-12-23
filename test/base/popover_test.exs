defmodule FlintUI.Base.PopoverTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.popover id="pop">
        <button type="button">Open</button>
        <:content>
          <p>Account settings</p>
        </:content>
      </.popover>
      """
    end

    def positioned(assigns) do
      ~H"""
      <.popover
        id="pop"
        placement="top"
        align="end"
        offset={12}
        open_on_hover
        open_delay={120}
        close_delay={80}
        dismissible={false}
      >
        <button type="button">Open</button>
        <:content>Content</:content>
      </.popover>
      """
    end

    def with_arrow(assigns) do
      ~H"""
      <.popover id="pop" arrow>
        <button type="button">Open</button>
        <:content>Content</:content>
      </.popover>
      """
    end

    def opened(assigns) do
      ~H"""
      <.popover id="pop" opened>
        <button type="button">Open</button>
        <:content>Content</:content>
      </.popover>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.popover id="pop" aria_label="Account">
        <button type="button">Open</button>
        <:content>Content</:content>
      </.popover>
      """
    end

    def with_callbacks(assigns) do
      ~H"""
      <.popover id="pop" on_open="opened" on_close="closed" on_toggle="toggled">
        <button type="button">Open</button>
        <:content>Content</:content>
      </.popover>
      """
    end

    def portalled(assigns) do
      ~H"""
      <.popover id="pop" portal>
        <button type="button">Open</button>
        <:content>Content</:content>
      </.popover>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the root with the popover hook and default state" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="popover"])

    assert TestDOM.attr(document, root, "id") == "pop"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Popover"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-state") == "closed"
    assert TestDOM.attr(document, root, "data-opened") == "false"
    assert TestDOM.attr(document, root, "data-placement") == "bottom"
    assert TestDOM.attr(document, root, "data-align") == "center"
  end

  test "maps positioning and timing props to data attributes" do
    document = render(&TestComponent.positioned/1)
    root = ~s([data-element="popover"])

    assert TestDOM.attr(document, root, "data-placement") == "top"
    assert TestDOM.attr(document, root, "data-align") == "end"
    assert TestDOM.attr(document, root, "data-offset") == "12"
    assert TestDOM.attr(document, root, "data-open-delay") == "120"
    assert TestDOM.attr(document, root, "data-close-delay") == "80"
    assert TestDOM.attr(document, root, "data-open-on-hover") == ""
    assert TestDOM.attr(document, root, "data-dismissible") == nil
  end

  test "renders the content as a dialog in the top layer" do
    document = render(&TestComponent.default/1)
    content = ~s([data-part="content"])

    assert TestDOM.attr(document, content, "id") == "pop-content"
    assert TestDOM.attr(document, content, "role") == "dialog"
    assert TestDOM.attr(document, content, "popover") == "manual"
    assert TestDOM.attr(document, content, "tabindex") == "-1"
    assert TestDOM.attr(document, content, "data-state") == "closed"
    assert TestDOM.text(document, content) =~ "Account settings"
  end

  test "reflects the opened state on the root" do
    document = render(&TestComponent.opened/1)
    root = ~s([data-element="popover"])

    assert TestDOM.attr(document, root, "data-state") == "open"
    assert TestDOM.attr(document, root, "data-opened") == "true"
  end

  test "renders a decorative arrow only when enabled" do
    document = render(&TestComponent.default/1)
    assert TestDOM.empty?(document, ~s([data-part="arrow"]))

    document = render(&TestComponent.with_arrow/1)
    assert TestDOM.attr(document, ~s([data-part="arrow"]), "aria-hidden") == "true"
  end

  test "forwards accessible name and server callbacks" do
    document = render(&TestComponent.labelled/1)
    assert TestDOM.attr(document, ~s([data-part="content"]), "aria-label") == "Account"

    document = render(&TestComponent.with_callbacks/1)
    root = ~s([data-element="popover"])
    assert TestDOM.attr(document, root, "data-on-open") == "opened"
    assert TestDOM.attr(document, root, "data-on-close") == "closed"
    assert TestDOM.attr(document, root, "data-on-toggle") == "toggled"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.positioned/1, []},
      {&TestComponent.with_arrow/1, []},
      {&TestComponent.opened/1, []},
      {&TestComponent.labelled/1, []},
      {&TestComponent.with_callbacks/1, []},
      {&TestComponent.portalled/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Popover, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    popover = FlintUI.Base.Popover

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(popover, default, "closed")
    PartsContract.assert_state(popover, default, "open", false)

    opened = render(&TestComponent.opened/1)
    PartsContract.assert_state(popover, opened, "open")
    PartsContract.assert_state(popover, opened, "closed", false)
  end
end
