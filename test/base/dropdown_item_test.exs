defmodule FlintUI.Base.DropdownItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def button(assigns) do
      ~H"""
      <.dropdown_item>Settings</.dropdown_item>
      """
    end

    def with_intent(assigns) do
      ~H"""
      <.dropdown_item intent="danger">Delete</.dropdown_item>
      """
    end

    def disabled_button(assigns) do
      ~H"""
      <.dropdown_item disabled>Settings</.dropdown_item>
      """
    end

    def link(assigns) do
      ~H"""
      <.dropdown_item href="https://example.com" target="_blank">Billing</.dropdown_item>
      """
    end

    def navigate(assigns) do
      ~H"""
      <.dropdown_item navigate="/account">Account</.dropdown_item>
      """
    end

    def disabled_link(assigns) do
      ~H"""
      <.dropdown_item href="/account" disabled>Account</.dropdown_item>
      """
    end

    def custom(assigns) do
      ~H"""
      <.dropdown_item custom>
        <p>Signed in as ada@example.com</p>
      </.dropdown_item>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a native button with the menuitem wiring" do
    document = render(&TestComponent.button/1)
    root = ~s([data-element="dropdown_item"])

    assert TestDOM.count(document, ~s(button[data-element="dropdown_item"])) == 1
    assert TestDOM.attr(document, root, "type") == "button"
    assert TestDOM.attr(document, root, "role") == "menuitem"
    assert TestDOM.attr(document, root, "tabindex") == "-1"
    assert TestDOM.attr(document, root, "data-part") == "item"
    assert TestDOM.attr(document, root, "data-intent") == "neutral"
  end

  test "forwards intent" do
    document = render(&TestComponent.with_intent/1)

    assert TestDOM.attr(document, ~s([data-element="dropdown_item"]), "data-intent") == "danger"
  end

  test "renders a disabled button with the native state" do
    document = render(&TestComponent.disabled_button/1)
    root = ~s([data-element="dropdown_item"])

    assert TestDOM.attr(document, root, "disabled") == ""
    assert TestDOM.attr(document, root, "aria-disabled") == "true"
    assert TestDOM.attr(document, root, "data-disabled") == ""
  end

  test "renders an anchor with the menuitem role for links" do
    document = render(&TestComponent.link/1)
    root = ~s([data-element="dropdown_item"])

    assert TestDOM.count(document, ~s(a[data-element="dropdown_item"])) == 1
    assert TestDOM.attr(document, root, "href") == "https://example.com"
    assert TestDOM.attr(document, root, "target") == "_blank"
    assert TestDOM.attr(document, root, "role") == "menuitem"
    assert TestDOM.attr(document, root, "tabindex") == "-1"
  end

  test "uses the LiveView link for navigate" do
    document = render(&TestComponent.navigate/1)
    root = ~s([data-element="dropdown_item"])

    assert TestDOM.attr(document, root, "href") == "/account"
    assert TestDOM.attr(document, root, "data-phx-link") == "redirect"
    assert TestDOM.attr(document, root, "role") == "menuitem"
  end

  test "a disabled link drops its destination and stays discoverable" do
    document = render(&TestComponent.disabled_link/1)
    root = ~s([data-element="dropdown_item"])

    assert TestDOM.empty?(document, ~s(#{root}[href]))
    assert TestDOM.attr(document, root, "role") == "menuitem"
    assert TestDOM.attr(document, root, "aria-disabled") == "true"
    assert TestDOM.attr(document, root, "data-disabled") == ""
  end

  test "a custom item is a non-interactive content block" do
    document = render(&TestComponent.custom/1)
    root = ~s([data-element="dropdown_item"])

    assert TestDOM.count(document, ~s(div[data-element="dropdown_item"])) == 1
    assert TestDOM.attr(document, root, "data-custom") == ""
    assert TestDOM.empty?(document, ~s(#{root}[role]))
    assert TestDOM.empty?(document, ~s(#{root}[tabindex]))
    assert TestDOM.text(document, root) =~ "Signed in as ada@example.com"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.button/1, ["type"]},
      {&TestComponent.with_intent/1, ["type"]},
      {&TestComponent.disabled_button/1, ["type"]},
      {&TestComponent.link/1, ["href", "target"]},
      {&TestComponent.navigate/1, ["href", "data-phx-link", "data-phx-link-state"]},
      {&TestComponent.disabled_link/1, []},
      {&TestComponent.custom/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.DropdownItem, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    item = FlintUI.Base.DropdownItem

    button = render(&TestComponent.button/1)
    PartsContract.assert_state(item, button, "disabled", false)
    PartsContract.assert_state(item, button, "custom", false)
    PartsContract.assert_state(item, button, "active", false)

    disabled = render(&TestComponent.disabled_button/1)
    PartsContract.assert_state(item, disabled, "disabled")
    PartsContract.assert_state(item, disabled, "custom", false)

    disabled_link = render(&TestComponent.disabled_link/1)
    PartsContract.assert_state(item, disabled_link, "disabled")

    custom = render(&TestComponent.custom/1)
    PartsContract.assert_state(item, custom, "custom")
    PartsContract.assert_state(item, custom, "disabled", false)

    # The active state is applied by the dropdown hook's roving focus.
    link = render(&TestComponent.link/1)
    PartsContract.assert_state(item, link, "active", false)
  end
end
