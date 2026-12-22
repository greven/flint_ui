defmodule FlintUI.Styled.BreadcrumbsTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    module = Module.concat([FlintUITest, Styled, BreadcrumbsTrail])

    Code.compile_string(~s'''
    defmodule #{inspect(module)} do
      use Phoenix.Component

      #{FlintUI.Generator.component_source(:breadcrumbs)}
      #{FlintUI.Generator.component_source(:breadcrumbs_item)}

      def defaults(assigns) do
        ~H"""
        <.breadcrumbs>
          <.breadcrumbs_item navigate="/" icon="lucide-house" aria-label="Home" />
          <.breadcrumbs_item navigate="/blog" separator="slash">Blog</.breadcrumbs_item>
          <.breadcrumbs_item current separator="slash">Post</.breadcrumbs_item>
        </.breadcrumbs>
        """
      end

      def labelled(assigns) do
        ~H"""
        <.breadcrumbs label="Trail">
          <.breadcrumbs_item separator="slash" text="Home" />
          <.breadcrumbs_item current text="Post" />
        </.breadcrumbs>
        """
      end
    end
    ''')

    %{wrapper: module}
  end

  test "maps the default trail onto the data hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :breadcrumbs, "data-breadcrumbs") == [""]
    assert attr(document, :breadcrumbs, "aria-label") == ["Breadcrumb"]

    list = part(document, "list")
    assert LazyHTML.tag(list) == ["ol"]

    items = LazyHTML.query(document, ~s([data-element="breadcrumbs_item"]))
    assert Enum.count(items) == 3
  end

  test "forwards a custom landmark label", %{wrapper: wrapper} do
    document = render(wrapper, :labelled)

    assert attr(document, :breadcrumbs, "aria-label") == ["Trail"]
  end
end
