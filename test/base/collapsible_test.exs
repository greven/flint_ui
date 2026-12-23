defmodule FlintUI.Base.CollapsibleTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.open/1, []},
      {&TestComponent.disabled/1, []},
      {&TestComponent.hidden_until_found/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Collapsible, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    collapsible = FlintUI.Base.Collapsible

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(collapsible, default, "closed")
    PartsContract.assert_state(collapsible, default, "open", false)
    PartsContract.assert_state(collapsible, default, "disabled", false)
    PartsContract.assert_state(collapsible, default, "animating", false)

    open = render(&TestComponent.open/1)
    PartsContract.assert_state(collapsible, open, "open")
    PartsContract.assert_state(collapsible, open, "closed", false)

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(collapsible, disabled, "disabled")
    PartsContract.assert_state(collapsible, disabled, "closed")

    # The animating state is applied by the hook while the panel animates.
    hidden_until_found = render(&TestComponent.hidden_until_found/1)
    PartsContract.assert_state(collapsible, hidden_until_found, "animating", false)
  end
end
