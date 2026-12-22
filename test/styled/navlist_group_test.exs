defmodule FlintUI.Styled.NavlistGroupTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    module = Module.concat([FlintUITest, Styled, NavlistGroupSet])

    Code.compile_string(~s'''
    defmodule #{inspect(module)} do
      use Phoenix.Component

      #{FlintUI.Generator.component_source(:navlist)}
      #{FlintUI.Generator.component_source(:navlist_item)}
      #{FlintUI.Generator.component_source(:navlist_group)}

      def collapsible(assigns) do
        ~H"""
        <.navlist>
          <.navlist_group label="Guides" variant="nav" icon="lucide-book" open divider>
            <.navlist_item navigate="/guides">Theming</.navlist_item>
          </.navlist_group>
        </.navlist>
        """
      end

      def static(assigns) do
        ~H"""
        <.navlist>
          <.navlist_group label="Overview" collapsible={false}>
            <.navlist_item navigate="/docs">Introduction</.navlist_item>
          </.navlist_group>
        </.navlist>
        """
      end

      def with_action(assigns) do
        ~H"""
        <.navlist>
          <.navlist_group label="Guides">
            <:action class="action-class">
              <button type="button" aria-label="Guide actions">More</button>
            </:action>
            <.navlist_item navigate="/guides">Theming</.navlist_item>
          </.navlist_group>
        </.navlist>
        """
      end
    end
    ''')

    %{wrapper: module}
  end

  test "renders a collapsible group with trigger and state", %{wrapper: wrapper} do
    document = render(wrapper, :collapsible)

    assert attr(document, :navlist_group, "data-navlist_group") == [""]
    assert attr(document, :navlist_group, "data-variant") == ["nav"]
    assert attr(document, :navlist_group, "data-divider") == [""]
    assert attr(document, :navlist_group, "data-state") == ["open"]

    trigger = part(document, "trigger")
    assert LazyHTML.tag(trigger) == ["button"]
    assert part_attr(document, "trigger", "aria-expanded") == ["true"]
    assert LazyHTML.text(trigger) =~ "Guides"
    assert LazyHTML.query(trigger, "[data-element='icon'].lucide-book")
  end

  test "renders a static group without a trigger", %{wrapper: wrapper} do
    document = render(wrapper, :static)

    assert attr(document, :navlist_group, "data-static") == [""]

    header = part(document, "header")
    assert LazyHTML.tag(header) == ["div"]
    assert LazyHTML.text(header) =~ "Overview"

    assert count_part(document, "trigger") == 0
  end

  test "renders an action slot beside the header", %{wrapper: wrapper} do
    document = render(wrapper, :with_action)

    action = part(document, "action")
    assert LazyHTML.attribute(action, "class") == ["action-class"]
    assert LazyHTML.text(action) |> String.trim() == "More"
  end
end
