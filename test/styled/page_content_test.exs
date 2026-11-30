defmodule FlintUI.Styled.PageContentTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:page_content, ~S'''
      def defaults(assigns) do
        ~H"""
        <.page_content>
          <p>First</p>
        </.page_content>
        """
      end

      def props(assigns) do
        ~H"""
        <.page_content gap="sm" as="main" id="content" class="custom" data-testid="content">
          <p>Body</p>
        </.page_content>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default page content hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :page_content, "data-page_content") == [""]
    assert attr(document, :page_content, "data-gap") == ["xl"]
  end

  test "maps every styled prop and forwards the rest", %{wrapper: wrapper} do
    document = render(wrapper, :props)

    assert attr(document, :page_content, "data-gap") == ["sm"]
    assert attr(document, :page_content, "id") == ["content"]
    assert attr(document, :page_content, "class") == ["custom"]
    assert attr(document, :page_content, "data-testid") == ["content"]
    assert LazyHTML.tag(root(document, :page_content)) == ["main"]
  end
end
