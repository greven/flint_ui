defmodule FlintUI.Styled.NavbarMenuItemTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    module = Module.concat([FlintUITest, Styled, NavbarMenuItemSet])

    Code.compile_string(~s'''
    defmodule #{inspect(module)} do
      use Phoenix.Component

      #{FlintUI.Generator.component_source(:navbar)}
      #{FlintUI.Generator.component_source(:navbar_menu)}
      #{FlintUI.Generator.component_source(:navbar_menu_item)}

      def link(assigns) do
        ~H"""
        <.navbar>
          <.navbar_menu label="Products">
            <.navbar_menu_item navigate="/products">Overview</.navbar_menu_item>
          </.navbar_menu>
        </.navbar>
        """
      end

      def active(assigns) do
        ~H"""
        <.navbar>
          <.navbar_menu label="Products">
            <.navbar_menu_item navigate="/products" active>Overview</.navbar_menu_item>
          </.navbar_menu>
        </.navbar>
        """
      end

      def disabled(assigns) do
        ~H"""
        <.navbar>
          <.navbar_menu label="Products">
            <.navbar_menu_item navigate="/products" disabled>Overview</.navbar_menu_item>
          </.navbar_menu>
        </.navbar>
        """
      end

      def with_icon(assigns) do
        ~H"""
        <.navbar>
          <.navbar_menu label="Products">
            <.navbar_menu_item icon="lucide-box" text="Overview" />
          </.navbar_menu>
        </.navbar>
        """
      end
    end
    ''')

    %{wrapper: module}
  end

  test "renders a linked menu item with the styled marker", %{wrapper: wrapper} do
    document = render(wrapper, :link)

    assert attr(document, :navbar_menu_item, "data-navbar_menu_item") == [""]

    item = root(document, :navbar_menu_item)
    assert LazyHTML.tag(item) == ["li"]

    content = LazyHTML.query(item, ~s([data-part="content"]))
    assert LazyHTML.tag(content) == ["a"]
    assert LazyHTML.text(content) |> String.trim() == "Overview"
  end

  test "marks the active item with data-active and aria-current", %{wrapper: wrapper} do
    document = render(wrapper, :active)

    assert attr(document, :navbar_menu_item, "data-active") == [""]

    item = root(document, :navbar_menu_item)
    content = LazyHTML.query(item, ~s([data-part="content"]))
    assert LazyHTML.attribute(content, "aria-current") == ["page"]
  end

  test "renders a disabled item as non-focusable text", %{wrapper: wrapper} do
    document = render(wrapper, :disabled)

    assert attr(document, :navbar_menu_item, "data-disabled") == [""]

    item = root(document, :navbar_menu_item)
    content = LazyHTML.query(item, ~s([data-part="content"]))
    assert LazyHTML.tag(content) == ["span"]
    assert LazyHTML.attribute(content, "aria-disabled") == ["true"]
  end

  test "renders icon and text content attrs", %{wrapper: wrapper} do
    document = render(wrapper, :with_icon)
    item = root(document, :navbar_menu_item)

    assert LazyHTML.query(item, "[data-element='icon'].lucide-box")
    assert LazyHTML.text(item) |> String.trim() == "Overview"
  end
end
