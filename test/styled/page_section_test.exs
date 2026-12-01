defmodule FlintUI.Styled.PageSectionTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:page_section, ~S'''
      def defaults(assigns) do
        ~H"""
        <.page_section id="section" title="Recent orders" description="The last seven days.">
          <:actions><button type="button">Export</button></:actions>
          <p>Rows</p>
        </.page_section>
        """
      end

      def props(assigns) do
        ~H"""
        <.page_section
          id="section"
          title="Activity"
          title_as="h3"
          headline="Workspace"
          orientation="horizontal"
          justify="start"
          class="custom"
          data-testid="section"
        >
          <:leading class="leading-class">W</:leading>
          <:actions class="actions-class">View all</:actions>
          <p>Rows</p>
        </.page_section>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the page section marker and the default orientation", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :page_section, "data-page_section") == [""]
    assert attr(document, :page_section, "data-orientation") == ["vertical"]
    assert attr(document, :page_section, "data-justify") == ["between"]
    assert attr(document, :page_section, "id") == ["section"]
    assert part(document, "title") |> LazyHTML.tag() == ["h2"]
    assert LazyHTML.text(part(document, "body")) |> String.trim() == "Rows"
    assert LazyHTML.text(part(document, "actions")) |> String.trim() == "Export"
  end

  test "maps the orientation and forwards the rest and slots", %{wrapper: wrapper} do
    document = render(wrapper, :props)

    assert attr(document, :page_section, "data-orientation") == ["horizontal"]
    assert attr(document, :page_section, "data-justify") == ["start"]
    assert attr(document, :page_section, "class") == ["custom"]
    assert attr(document, :page_section, "data-testid") == ["section"]
    assert part(document, "title") |> LazyHTML.tag() == ["h3"]
    assert LazyHTML.text(part(document, "headline")) |> String.trim() == "Workspace"
    assert part_attr(document, "leading", "class") == ["leading-class"]
    assert part_attr(document, "actions", "class") == ["actions-class"]
  end
end
