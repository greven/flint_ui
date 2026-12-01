defmodule FlintUI.Styled.PageHeaderTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:page_header, ~S'''
      def defaults(assigns) do
        ~H"""
        <.page_header
          id="page-header"
          title="Dashboard"
          description="Everything happening in your workspace."
        >
          <:breadcrumbs><span>Home / Dashboard</span></:breadcrumbs>
          <:meta><span class="meta">Live</span></:meta>
          <:actions><button type="button">New</button></:actions>
          <:tabs><span>Overview</span></:tabs>
        </.page_header>
        """
      end

      def props(assigns) do
        ~H"""
        <.page_header
          id="page-header"
          title="Reports"
          title_as="h2"
          as="div"
          description="Monthly numbers."
          sticky={false}
          surface="transparent"
          outline={false}
          align="start"
          class="custom"
          data-testid="page-header"
        >
          <:breadcrumbs class="crumbs-class">Home</:breadcrumbs>
          <:leading class="leading-class">Menu</:leading>
          <:actions class="actions-class">New</:actions>
        </.page_header>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default page header hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :page_header, "data-page_header") == [""]
    assert attr(document, :page_header, "data-sticky") == [""]
    assert attr(document, :page_header, "data-surface") == ["solid"]
    assert attr(document, :page_header, "data-outline") == [""]
    assert attr(document, :page_header, "data-align") == ["center"]
    assert attr(document, :page_header, "id") == ["page-header"]
  end

  test "maps every styled prop and forwards the rest", %{wrapper: wrapper} do
    document = render(wrapper, :props)

    assert attr(document, :page_header, "data-sticky") == []
    assert attr(document, :page_header, "data-surface") == ["transparent"]
    assert attr(document, :page_header, "data-outline") == []
    assert attr(document, :page_header, "data-align") == ["start"]
    assert attr(document, :page_header, "class") == ["custom"]
    assert attr(document, :page_header, "data-testid") == ["page-header"]

    assert LazyHTML.tag(part(document, "title")) == ["h2"]
    assert LazyHTML.text(part(document, "title")) |> String.trim() == "Reports"

    assert part_attr(document, "breadcrumbs", "class") == ["crumbs-class"]
    assert part_attr(document, "leading", "class") == ["leading-class"]
    assert part_attr(document, "actions", "class") == ["actions-class"]
  end
end
