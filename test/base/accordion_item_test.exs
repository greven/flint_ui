defmodule FlintUI.Base.AccordionItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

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
end
