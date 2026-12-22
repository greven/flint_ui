defmodule FlintUI.Styled.NavlistItemTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    module = Module.concat([FlintUITest, Styled, NavlistItemSet])

    Code.compile_string(~s'''
    defmodule #{inspect(module)} do
      use Phoenix.Component

      #{FlintUI.Generator.component_source(:navlist)}
      #{FlintUI.Generator.component_source(:navlist_item)}

      def link(assigns) do
        ~H"""
        <.navlist>
          <.navlist_item navigate="/docs">Overview</.navlist_item>
        </.navlist>
        """
      end

      def active(assigns) do
        ~H"""
        <.navlist>
          <.navlist_item navigate="/docs" active>Overview</.navlist_item>
        </.navlist>
        """
      end

      def disabled(assigns) do
        ~H"""
        <.navlist>
          <.navlist_item navigate="/docs" disabled>Overview</.navlist_item>
        </.navlist>
        """
      end

      def with_icons(assigns) do
        ~H"""
        <.navlist>
          <.navlist_item icon="lucide-house" trailing_icon="lucide-arrow-up-right" text="Home" />
        </.navlist>
        """
      end
    end
    ''')

    %{wrapper: module}
  end

  test "renders a linked item with the styled marker", %{wrapper: wrapper} do
    document = render(wrapper, :link)

    assert attr(document, :navlist_item, "data-navlist_item") == [""]

    item = root(document, :navlist_item)
    assert LazyHTML.tag(item) == ["li"]

    content = LazyHTML.query(item, ~s([data-part="content"]))
    assert LazyHTML.tag(content) == ["a"]
  end

  test "marks the active item with data-active and aria-current", %{wrapper: wrapper} do
    document = render(wrapper, :active)

    assert attr(document, :navlist_item, "data-active") == [""]

    item = root(document, :navlist_item)
    content = LazyHTML.query(item, ~s([data-part="content"]))
    assert LazyHTML.attribute(content, "aria-current") == ["page"]
  end

  test "renders a disabled item as non-focusable text", %{wrapper: wrapper} do
    document = render(wrapper, :disabled)

    assert attr(document, :navlist_item, "data-disabled") == [""]

    item = root(document, :navlist_item)
    content = LazyHTML.query(item, ~s([data-part="content"]))
    assert LazyHTML.tag(content) == ["span"]
    assert LazyHTML.attribute(content, "aria-disabled") == ["true"]
  end

  test "renders icon and text content attrs", %{wrapper: wrapper} do
    document = render(wrapper, :with_icons)
    item = root(document, :navlist_item)

    assert LazyHTML.query(item, "[data-element='icon'].lucide-house")
    assert LazyHTML.query(item, "[data-element='icon'].lucide-arrow-up-right")
    assert LazyHTML.text(item) |> String.trim() == "Home"
  end
end
