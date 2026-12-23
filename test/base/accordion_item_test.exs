defmodule FlintUI.Base.AccordionItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.accordion_item id="item" label="Shipping">
        <:panel>Body</:panel>
      </.accordion_item>
      """
    end

    def expanded(assigns) do
      ~H"""
      <.accordion_item id="item" label="Shipping" expanded>
        <:panel>Body</:panel>
      </.accordion_item>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.accordion_item id="item" label="Shipping" disabled>
        <:panel>Body</:panel>
      </.accordion_item>
      """
    end

    def custom_indicator(assigns) do
      ~H"""
      <.accordion_item id="item" label="Shipping">
        <:indicator><span data-test="custom">+</span></:indicator>
        <:panel>Body</:panel>
      </.accordion_item>
      """
    end

    def heading_none(assigns) do
      ~H"""
      <.accordion_item id="item" label="Shipping" heading="none">
        <:panel>Body</:panel>
      </.accordion_item>
      """
    end

    def custom_header(assigns) do
      ~H"""
      <.accordion_item id="item" label="Shipping">
        <:header phx-click="focus_step">Shipping</:header>
        <:panel>Body</:panel>
      </.accordion_item>
      """
    end

    def panel_class(assigns) do
      ~H"""
      <.accordion_item id="item" label="Shipping">
        <:panel class="padded">Body</:panel>
      </.accordion_item>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the root with data-element, data-part, and closed state" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="accordion_item"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-state") == "closed"
    assert TestDOM.attr(document, root, "id") == "item"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Collapsible"
  end

  test "expanded reflects the open state" do
    document = render(&TestComponent.expanded/1)
    root = ~s([data-element="accordion_item"])

    assert TestDOM.attr(document, root, "data-state") == "open"
  end

  test "disabled marks the root and the trigger" do
    document = render(&TestComponent.disabled/1)

    assert TestDOM.attr(document, ~s([data-element="accordion_item"]), "data-disabled") == ""
    assert TestDOM.attr(document, ~s([data-part="trigger"]), "aria-disabled") == "true"
    assert TestDOM.attr(document, ~s([data-part="trigger"]), "disabled") == ""
  end

  test "the trigger is a button with ARIA wiring to the panel" do
    document = render(&TestComponent.default/1)
    trigger = ~s([data-part="trigger"])

    assert TestDOM.attr(document, trigger, "type") == "button"
    assert TestDOM.attr(document, trigger, "id") == "item-header"
    assert TestDOM.attr(document, trigger, "aria-controls") == "item-content"
    assert TestDOM.attr(document, trigger, "aria-expanded") == "false"
    assert TestDOM.text(document, trigger) == "Shipping"
  end

  test "the panel is a labelled region linked to the trigger" do
    document = render(&TestComponent.default/1)
    content = ~s([data-part="content"])

    assert TestDOM.attr(document, content, "id") == "item-content"
    assert TestDOM.attr(document, content, "role") == "region"
    assert TestDOM.attr(document, content, "aria-labelledby") == "item-header"
    assert TestDOM.attr(document, content, "hidden") == ""
  end

  test "renders the default chevron indicator" do
    document = render(&TestComponent.default/1)
    indicator = ~s([data-part="indicator"])

    assert TestDOM.count(document, indicator) == 1
    assert TestDOM.attr(document, indicator, "data-default") == ""
    assert TestDOM.attr(document, indicator, "aria-hidden") == "true"
  end

  test "a custom indicator slot replaces the default chevron" do
    document = render(&TestComponent.custom_indicator/1)
    indicator = ~s([data-part="indicator"])

    assert TestDOM.count(document, ~s(#{indicator} [data-test="custom"])) == 1
    assert TestDOM.empty?(document, ~s(#{indicator}[data-default]))
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.expanded/1, []},
      {&TestComponent.disabled/1, []},
      {&TestComponent.custom_indicator/1, []},
      {&TestComponent.heading_none/1, []},
      {&TestComponent.custom_header/1, ["phx-click"]},
      {&TestComponent.panel_class/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.AccordionItem, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    item = FlintUI.Base.AccordionItem

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(item, default, "closed")
    PartsContract.assert_state(item, default, "open", false)
    PartsContract.assert_state(item, default, "disabled", false)
    # JS-driven while the hook animates the panel.
    PartsContract.assert_state(item, default, "animating", false)

    expanded = render(&TestComponent.expanded/1)
    PartsContract.assert_state(item, expanded, "open")
    PartsContract.assert_state(item, expanded, "closed", false)

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(item, disabled, "disabled")
    PartsContract.assert_state(item, disabled, "open", false)
  end
end
