defmodule FlintUI.Base.DropdownTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.dropdown id="menu" label="Actions">
        <.dropdown_item>Settings</.dropdown_item>
      </.dropdown>
      """
    end

    def positioned(assigns) do
      ~H"""
      <.dropdown id="menu" label="Actions" placement="top" align="end" offset={12} open_on_hover>
        <.dropdown_item>Settings</.dropdown_item>
      </.dropdown>
      """
    end

    def custom_trigger(assigns) do
      ~H"""
      <.dropdown id="menu">
        <:trigger :let={attrs}>
          <button {attrs} class="custom">Custom</button>
        </:trigger>
        <.dropdown_item>Settings</.dropdown_item>
      </.dropdown>
      """
    end

    def with_arrow(assigns) do
      ~H"""
      <.dropdown id="menu" label="Actions" arrow>
        <.dropdown_item>Settings</.dropdown_item>
      </.dropdown>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the root with the dropdown identity and hook" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="dropdown"])

    assert TestDOM.attr(document, root, "id") == "menu"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Dropdown"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-state") == "closed"
  end

  test "forwards positioning options to data hooks" do
    document = render(&TestComponent.positioned/1)
    root = ~s([data-element="dropdown"])

    assert TestDOM.attr(document, root, "data-placement") == "top"
    assert TestDOM.attr(document, root, "data-align") == "end"
    assert TestDOM.attr(document, root, "data-offset") == "12"
    assert TestDOM.attr(document, root, "data-open-on-hover") == ""
  end

  test "renders the default trigger as a button with ARIA wiring" do
    document = render(&TestComponent.default/1)
    trigger = ~s([data-part="trigger"])

    assert TestDOM.attr(document, trigger, "type") == "button"
    assert TestDOM.attr(document, trigger, "id") == "menu-trigger"
    assert TestDOM.attr(document, trigger, "aria-haspopup") == "menu"
    assert TestDOM.attr(document, trigger, "aria-expanded") == "false"
    assert TestDOM.attr(document, trigger, "aria-controls") == "menu-content"
    assert TestDOM.text(document, trigger) =~ "Actions"
  end

  test "a trigger slot overrides the default trigger" do
    document = render(&TestComponent.custom_trigger/1)
    trigger = ~s([data-part="trigger"])

    assert TestDOM.attr(document, trigger, "id") == "menu-trigger"
    assert TestDOM.attr(document, trigger, "aria-haspopup") == "menu"
    assert TestDOM.attr(document, trigger, "class") == "custom"
    assert TestDOM.text(document, trigger) |> String.trim() == "Custom"
  end

  test "renders the content as a menu in the top layer" do
    document = render(&TestComponent.default/1)
    content = ~s([data-part="content"])

    assert TestDOM.attr(document, content, "role") == "menu"
    assert TestDOM.attr(document, content, "aria-labelledby") == "menu-trigger"
    assert TestDOM.attr(document, content, "popover") == "manual"
    assert TestDOM.attr(document, content, "data-state") == "closed"
  end

  test "renders the arrow only when requested" do
    assert TestDOM.empty?(render(&TestComponent.default/1), ~s([data-part="arrow"]))
    assert TestDOM.count(render(&TestComponent.with_arrow/1), ~s([data-part="arrow"])) == 1
  end
end
