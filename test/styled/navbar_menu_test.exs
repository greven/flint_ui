defmodule FlintUI.Styled.NavbarMenuTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    module = Module.concat([FlintUITest, Styled, NavbarMenuSet])

    Code.compile_string(~s'''
    defmodule #{inspect(module)} do
      use Phoenix.Component

      #{FlintUI.Generator.component_source(:navbar)}
      #{FlintUI.Generator.component_source(:navbar_menu)}
      #{FlintUI.Generator.component_source(:navbar_menu_item)}

      def defaults(assigns) do
        ~H"""
        <.navbar>
          <.navbar_menu label="Products">
            <.navbar_menu_item navigate="/products">Overview</.navbar_menu_item>
          </.navbar_menu>
        </.navbar>
        """
      end

      def open_menu(assigns) do
        ~H"""
        <.navbar>
          <.navbar_menu
            id="products"
            label="Products"
            icon="lucide-box"
            open
            active
            open_on_hover
            position="end"
            class="extra"
            data-role="test"
          >
            <.navbar_menu_item navigate="/products">Overview</.navbar_menu_item>
          </.navbar_menu>
        </.navbar>
        """
      end

      def custom_indicator(assigns) do
        ~H"""
        <.navbar>
          <.navbar_menu label="Products">
            <:indicator class="caret"><span>v</span></:indicator>
            <.navbar_menu_item navigate="/products">Overview</.navbar_menu_item>
          </.navbar_menu>
        </.navbar>
        """
      end
    end
    ''')

    %{wrapper: module}
  end

  test "renders the styled menu with trigger and default indicator", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :navbar_menu, "data-navbar_menu") == [""]

    trigger = part(document, "trigger")
    assert LazyHTML.tag(trigger) == ["button"]
    assert part_attr(document, "trigger", "aria-expanded") == ["false"]
    assert LazyHTML.text(trigger) =~ "Products"

    assert count_part(document, "indicator") == 1
    assert part_attr(document, "indicator", "data-default") == [""]
  end

  test "forwards open state, position, icons, and rest attributes", %{wrapper: wrapper} do
    document = render(wrapper, :open_menu)
    menu = root(document, :navbar_menu)

    assert LazyHTML.attribute(menu, "id") == ["products"]
    assert LazyHTML.attribute(menu, "data-state") == ["open"]
    assert LazyHTML.attribute(menu, "data-active") == [""]
    assert LazyHTML.attribute(menu, "data-open-on-hover") == [""]
    assert LazyHTML.attribute(menu, "data-position") == ["end"]
    assert LazyHTML.attribute(menu, "class") == ["extra"]
    assert LazyHTML.attribute(menu, "data-role") == ["test"]

    trigger = part(document, "trigger")
    assert part_attr(document, "trigger", "aria-expanded") == ["true"]
    assert LazyHTML.query(trigger, "[data-element='icon'].lucide-box")
  end

  test "forwards a custom indicator slot", %{wrapper: wrapper} do
    document = render(wrapper, :custom_indicator)
    indicator = part(document, "indicator")

    assert LazyHTML.attribute(indicator, "class") == ["caret"]
    assert LazyHTML.text(indicator) |> String.trim() == "v"
    assert part_attr(document, "indicator", "data-default") == []
  end
end
