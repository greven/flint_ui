defmodule FlintUI.Base.DropdownSubTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.dropdown_sub menu="more">More</.dropdown_sub>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.dropdown_sub menu="more" disabled>More</.dropdown_sub>
      """
    end

    def no_hover(assigns) do
      ~H"""
      <.dropdown_sub menu="more" open_on_hover={false}>More</.dropdown_sub>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="dropdown_sub"])

  test "renders a submenu trigger linked to its menu with ARIA attributes" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, @selector, "role") == "menuitem"
    assert TestDOM.attr(document, @selector, "data-part") == "submenu-trigger"
    assert TestDOM.attr(document, @selector, "data-menu") == "more"
    assert TestDOM.attr(document, @selector, "aria-haspopup") == "menu"
    assert TestDOM.attr(document, @selector, "aria-expanded") == "false"
    assert TestDOM.attr(document, @selector, "aria-controls") == "more"
    assert TestDOM.attr(document, @selector, "id") == "more-trigger"
    assert TestDOM.text(document, @selector) =~ "More"
  end

  test "opens on hover by default" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, @selector, "data-open-on-hover") == ""
  end

  test "can opt out of hover opening" do
    document = render(&TestComponent.no_hover/1)

    assert TestDOM.attr(document, @selector, "data-open-on-hover") == nil
  end

  test "renders the decorative chevron indicator" do
    document = render(&TestComponent.default/1)

    indicator = ~s([data-part="submenu-indicator"])
    assert TestDOM.count(document, indicator) == 1
    assert TestDOM.attr(document, indicator, "aria-hidden") == "true"
  end

  test "a disabled trigger renders the native and ARIA disabled states" do
    document = render(&TestComponent.disabled/1)

    assert TestDOM.attr(document, @selector, "disabled") == ""
    assert TestDOM.attr(document, @selector, "aria-disabled") == "true"
    assert TestDOM.attr(document, @selector, "data-disabled") == ""
  end
end
