defmodule FlintUI.Styled.NavbarItemTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    module = Module.concat([FlintUITest, Styled, NavbarItemSet])

    Code.compile_string(~s'''
    defmodule #{inspect(module)} do
      use Phoenix.Component

      #{FlintUI.Generator.component_source(:navbar)}
      #{FlintUI.Generator.component_source(:navbar_item)}

      def link(assigns) do
        ~H"""
        <.navbar>
          <.navbar_item navigate="/">Home</.navbar_item>
        </.navbar>
        """
      end

      def active(assigns) do
        ~H"""
        <.navbar>
          <.navbar_item navigate="/projects" active>Projects</.navbar_item>
        </.navbar>
        """
      end

      def disabled(assigns) do
        ~H"""
        <.navbar>
          <.navbar_item navigate="/" disabled>Home</.navbar_item>
        </.navbar>
        """
      end

      def icons(assigns) do
        ~H"""
        <.navbar>
          <.navbar_item icon="lucide-house" trailing_icon="lucide-arrow-up-right" text="Home" />
        </.navbar>
        """
      end
    end
    ''')

    %{wrapper: module}
  end

  test "renders a linked item with the styled marker", %{wrapper: wrapper} do
    document = render(wrapper, :link)

    assert attr(document, :navbar_item, "data-navbar_item") == [""]
    assert LazyHTML.tag(root(document, :navbar_item)) == ["li"]

    content = part(document, "content")
    assert LazyHTML.tag(content) == ["a"]
  end

  test "marks the active item with data-active and aria-current", %{wrapper: wrapper} do
    document = render(wrapper, :active)

    assert attr(document, :navbar_item, "data-active") == [""]
    assert part_attr(document, "content", "aria-current") == ["page"]
  end

  test "renders a disabled item as non-focusable text", %{wrapper: wrapper} do
    document = render(wrapper, :disabled)

    assert attr(document, :navbar_item, "data-disabled") == [""]

    content = part(document, "content")
    assert LazyHTML.tag(content) == ["span"]
    assert part_attr(document, "content", "aria-disabled") == ["true"]
  end

  test "renders icon and text content attrs", %{wrapper: wrapper} do
    document = render(wrapper, :icons)
    item = root(document, :navbar_item)

    assert LazyHTML.query(item, "[data-element='icon'].lucide-house")
    assert LazyHTML.query(item, "[data-element='icon'].lucide-arrow-up-right")
    assert LazyHTML.text(item) |> String.trim() == "Home"
  end
end
