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
          <:headline><span>Home / Dashboard</span></:headline>
          <:actions><button type="button">New</button></:actions>
        </.page_header>
        """
      end

      def props(assigns) do
        ~H"""
        <.page_header
          id="page-header"
          title="Reports"
          title_as="h2"
          title_class="fl-text-2xl"
          description="Daily numbers"
          description_class="fl-text-md"
          sticky={false}
          surface="transparent"
          outline={false}
          align="start"
          class="custom"
        >
          <:leading class="leading-class">Menu</:leading>
          <:actions class="actions-class">New</:actions>
        </.page_header>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default styled hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :page_header, "data-page_header") == [""]
    assert attr(document, :page_header, "data-sticky") == []
    assert attr(document, :page_header, "data-surface") == ["transparent"]
    assert attr(document, :page_header, "data-outline") == []
    assert attr(document, :page_header, "data-align") == ["center"]
    assert attr(document, :page_header, "data-title-as") == ["h1"]
  end

  test "maps styled prop overrides onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :props)

    assert attr(document, :page_header, "data-sticky") == []
    assert attr(document, :page_header, "data-surface") == ["transparent"]
    assert attr(document, :page_header, "data-outline") == []
    assert attr(document, :page_header, "data-align") == ["start"]
    assert attr(document, :page_header, "data-title-as") == ["h2"]
    assert attr(document, :page_header, "class") == ["custom"]
  end

  test "forwards title_as and slot classes", %{wrapper: wrapper} do
    document = render(wrapper, :props)

    assert LazyHTML.tag(part(document, "title")) == ["h2"]
    assert part_attr(document, "title", "class") == ["fl-text-2xl"]
    assert part_attr(document, "description", "class") == ["fl-text-md"]
    assert part_attr(document, "leading", "class") == ["leading-class"]
    assert part_attr(document, "actions", "class") == ["actions-class"]
  end

  test "renders slot content", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.text(part(document, "headline")) |> String.trim() == "Home / Dashboard"
    assert LazyHTML.text(part(document, "actions")) |> String.trim() == "New"
  end
end
