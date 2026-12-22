defmodule FlintUI.Styled.BreadcrumbsItemTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:breadcrumbs_item, ~S'''
      def plain(assigns) do
        ~H"""
        <.breadcrumbs_item class="crumb" data-role="test">Home</.breadcrumbs_item>
        """
      end

      def link(assigns) do
        ~H"""
        <.breadcrumbs_item navigate="/" icon="lucide-house" aria-label="Home" />
        """
      end

      def current(assigns) do
        ~H"""
        <.breadcrumbs_item current text="Post" />
        """
      end

      def separator(assigns) do
        ~H"""
        <.breadcrumbs_item separator="slash" text="Blog" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "forwards class and data attributes to the item root", %{wrapper: wrapper} do
    document = render(wrapper, :plain)

    assert attr(document, :breadcrumbs_item, "data-breadcrumbs_item") == [""]
    assert attr(document, :breadcrumbs_item, "class") == ["crumb"]
    assert attr(document, :breadcrumbs_item, "data-role") == ["test"]
    assert attr(document, :breadcrumbs_item, "data-separator") == ["chevron"]
    assert LazyHTML.text(document) |> String.trim() == "Home"
  end

  test "renders a link with an icon and accessible name", %{wrapper: wrapper} do
    document = render(wrapper, :link)

    content = part(document, "content")
    assert LazyHTML.tag(content) == ["a"]
    assert LazyHTML.attribute(content, "href") == ["/"]
    assert LazyHTML.attribute(content, "aria-label") == ["Home"]
    assert LazyHTML.query(content, "[data-element='icon'].lucide-house") != []
  end

  test "marks the current item with aria-current", %{wrapper: wrapper} do
    document = render(wrapper, :current)

    assert attr(document, :breadcrumbs_item, "data-current") == [""]
    assert LazyHTML.text(document) |> String.trim() == "Post"

    content = part(document, "content")
    assert LazyHTML.attribute(content, "aria-current") == ["page"]
  end

  test "maps the separator prop onto the data hook", %{wrapper: wrapper} do
    document = render(wrapper, :separator)

    assert attr(document, :breadcrumbs_item, "data-separator") == ["slash"]
  end
end
