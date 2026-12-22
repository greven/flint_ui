defmodule FlintUI.Styled.PaginationTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:pagination, ~S'''
      def basic(assigns) do
        ~H"""
        <.pagination page={3} page_count={10} page_path={fn p -> "/posts?page=#{p}" end} />
        """
      end

      def customized(assigns) do
        ~H"""
        <.pagination
          page={2}
          page_count={5}
          page_path={fn p -> "/p/#{p}" end}
          variant="outline"
          active_variant="soft"
          color="primary"
          active_color="danger"
          size="lg"
          radius="xl"
          justify="end"
        />
        """
      end

      def first_page(assigns) do
        ~H"""
        <.pagination page={1} page_count={5} page_path={fn p -> "/p/#{p}" end} />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default hooks on the root", %{wrapper: wrapper} do
    document = render(wrapper, :basic)

    assert attr(document, :pagination, "data-pagination") == [""]
    assert attr(document, :pagination, "data-variant") == ["ghost"]
    assert attr(document, :pagination, "data-active-variant") == ["solid"]
    assert attr(document, :pagination, "data-color") == ["neutral"]
    assert attr(document, :pagination, "data-active-color") == ["primary"]
    assert attr(document, :pagination, "data-size") == ["md"]
    assert attr(document, :pagination, "data-radius") == ["md"]
    assert attr(document, :pagination, "data-justify") == ["center"]
  end

  test "maps custom props onto the root and the page controls", %{wrapper: wrapper} do
    document = render(wrapper, :customized)

    assert attr(document, :pagination, "data-variant") == ["outline"]
    assert attr(document, :pagination, "data-active-variant") == ["soft"]
    assert attr(document, :pagination, "data-color") == ["primary"]
    assert attr(document, :pagination, "data-active-color") == ["danger"]
    assert attr(document, :pagination, "data-size") == ["lg"]
    assert attr(document, :pagination, "data-radius") == ["xl"]
    assert attr(document, :pagination, "data-justify") == ["end"]

    pages = LazyHTML.query(document, ~s([data-part="page"]))

    for page <- pages do
      assert LazyHTML.attribute(page, "data-control") == [""]
      assert LazyHTML.attribute(page, "data-variant") == ["outline"]
      assert LazyHTML.attribute(page, "data-active-variant") == ["soft"]
      assert LazyHTML.attribute(page, "data-color") == ["primary"]
      assert LazyHTML.attribute(page, "data-active-color") == ["danger"]
      assert LazyHTML.attribute(page, "data-size") == ["lg"]
      assert LazyHTML.attribute(page, "data-radius") == ["xl"]
      assert LazyHTML.attribute(page, "data-square") == [""]
    end
  end

  test "marks the current page with data-state and aria-current", %{wrapper: wrapper} do
    document = render(wrapper, :basic)

    current = LazyHTML.query(document, ~s([data-part="page"][aria-current="page"]))

    assert LazyHTML.attribute(current, "data-state") == ["on"]
    assert LazyHTML.attribute(current, "aria-label") == ["Page 3"]
  end

  test "renders a disabled prev control on the first page", %{wrapper: wrapper} do
    document = render(wrapper, :first_page)
    prev = LazyHTML.query(document, ~s([data-part="prev"]))

    assert LazyHTML.attribute(prev, "data-disabled") == [""]
    assert LazyHTML.attribute(prev, "data-control") == [""]
    assert LazyHTML.attribute(prev, "aria-disabled") == ["true"]
  end
end
