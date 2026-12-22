defmodule FlintUI.Styled.NavlistTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    module = Module.concat([FlintUITest, Styled, NavlistSet])

    Code.compile_string(~s'''
    defmodule #{inspect(module)} do
      use Phoenix.Component

      #{FlintUI.Generator.component_source(:navlist)}
      #{FlintUI.Generator.component_source(:navlist_item)}
      #{FlintUI.Generator.component_source(:navlist_group)}

      def plain(assigns) do
        ~H"""
        <.navlist>
          <.navlist_item navigate="/docs">Overview</.navlist_item>
          <.navlist_item navigate="/docs/install" active>Install</.navlist_item>
        </.navlist>
        """
      end

      def railed(assigns) do
        ~H"""
        <.navlist label="Docs" size="lg" rail class="extra" data-role="test">
          <.navlist_item navigate="/docs">Overview</.navlist_item>
        </.navlist>
        """
      end

      def icon_only(assigns) do
        ~H"""
        <.navlist label="Main" icon_only>
          <.navlist_item icon="lucide-house" navigate="/" aria-label="Home" tooltip="Home" />
        </.navlist>
        """
      end
    end
    ''')

    %{wrapper: module}
  end

  test "maps items without a rail by default", %{wrapper: wrapper} do
    document = render(wrapper, :plain)

    assert attr(document, :navlist, "data-navlist") == [""]
    assert attr(document, :navlist, "data-size") == ["md"]
    assert attr(document, :navlist, "data-rail") == []
    assert attr(document, :navlist_item, "data-navlist_item") == ["", ""]
    assert List.last(attr(document, :navlist_item, "data-active")) == ""
  end

  test "maps rail, label, size, and rest attributes", %{wrapper: wrapper} do
    document = render(wrapper, :railed)

    assert attr(document, :navlist, "data-rail") == [""]
    assert attr(document, :navlist, "data-size") == ["lg"]
    assert attr(document, :navlist, "aria-label") == ["Docs"]
    assert attr(document, :navlist, "class") == ["extra"]
    assert attr(document, :navlist, "data-role") == ["test"]
  end

  test "renders an icon-only rail", %{wrapper: wrapper} do
    document = render(wrapper, :icon_only)

    assert attr(document, :navlist, "data-icon-only") == [""]

    item = root(document, :navlist_item)
    link = LazyHTML.query(item, ~s([data-part="content"]))
    assert LazyHTML.attribute(link, "aria-label") == ["Home"]
    assert LazyHTML.query(item, ~s([data-element="tooltip"]))
  end
end
