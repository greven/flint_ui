defmodule FlintUI.Base.CollapsibleTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.collapsible id="details">
        <:trigger :let={attrs}>
          <button {attrs}>Toggle</button>
        </:trigger>
        <:content :let={attrs}>
          <div {attrs}>Content</div>
        </:content>
      </.collapsible>
      """
    end

    def open(assigns) do
      ~H"""
      <.collapsible id="details" open>
        <:trigger :let={attrs}>
          <button {attrs}>Toggle</button>
        </:trigger>
        <:content :let={attrs}>
          <div {attrs}>Content</div>
        </:content>
      </.collapsible>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.collapsible id="details" disabled>
        <:trigger :let={attrs}>
          <button {attrs}>Toggle</button>
        </:trigger>
        <:content :let={attrs}>
          <div {attrs}>Content</div>
        </:content>
      </.collapsible>
      """
    end

    def hidden_until_found(assigns) do
      ~H"""
      <.collapsible id="details" hidden_until_found>
        <:trigger :let={attrs}>
          <button {attrs}>Toggle</button>
        </:trigger>
        <:content :let={attrs}>
          <div {attrs}>Content</div>
        </:content>
      </.collapsible>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the root with the collapsible identity and closed state" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="collapsible"])

    assert TestDOM.attr(document, root, "id") == "details"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Collapsible"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-state") == "closed"
  end

  test "reflects the open state on the root" do
    document = render(&TestComponent.open/1)

    assert TestDOM.attr(document, ~s([data-element="collapsible"]), "data-state") == "open"
  end

  test "wires the trigger with ARIA attributes" do
    document = render(&TestComponent.default/1)
    trigger = ~s([data-part="trigger"])

    assert TestDOM.attr(document, trigger, "type") == "button"
    assert TestDOM.attr(document, trigger, "aria-controls") == "details-content"
    assert TestDOM.attr(document, trigger, "aria-expanded") == "false"

    document = render(&TestComponent.open/1)
    assert TestDOM.attr(document, trigger, "aria-expanded") == "true"
  end

  test "reflects the disabled state on the trigger" do
    document = render(&TestComponent.disabled/1)
    trigger = ~s([data-part="trigger"])

    assert TestDOM.attr(document, trigger, "disabled") == ""
    assert TestDOM.attr(document, trigger, "aria-disabled") == "true"
    assert TestDOM.attr(document, trigger, "data-disabled") == ""
  end

  test "hides the content while closed and shows it while open" do
    document = render(&TestComponent.default/1)
    content = ~s([data-part="content"])

    assert TestDOM.attr(document, content, "id") == "details-content"
    assert TestDOM.attr(document, content, "hidden") == ""

    document = render(&TestComponent.open/1)
    assert TestDOM.attr(document, content, "hidden") == nil
  end

  test "uses hidden=until-found when requested" do
    document = render(&TestComponent.hidden_until_found/1)

    assert TestDOM.attr(document, ~s([data-part="content"]), "hidden") == "until-found"
  end
end
