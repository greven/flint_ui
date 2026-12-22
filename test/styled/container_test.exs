defmodule FlintUI.Styled.ContainerTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:container, ~S'''
      def defaults(assigns) do
        ~H"""
        <.container>
          <p>Content</p>
        </.container>
        """
      end

      def token(assigns) do
        ~H"""
        <.container size="md">
          <p>Content</p>
        </.container>
        """
      end

      def fluid(assigns) do
        ~H"""
        <.container size="fluid">
          <p>Content</p>
        </.container>
        """
      end

      def numeric(assigns) do
        ~H"""
        <.container size={720}>
          <p>Content</p>
        </.container>
        """
      end

      def responsive(assigns) do
        ~H"""
        <.container size={%{base: "sm", md: "xl"}}>
          <p>Content</p>
        </.container>
        """
      end

      def as_section(assigns) do
        ~H"""
        <.container as="section" size="lg" class="custom" aria-label="Main">
          <p>Content</p>
        </.container>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the container hook with no size by default", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :container, "data-container") == [""]
    assert attr(document, :container, "data-size") == []
    assert attr(document, :container, "style") == []
  end

  test "maps a token onto the data-size hook", %{wrapper: wrapper} do
    document = render(wrapper, :token)

    assert attr(document, :container, "data-size") == ["md"]
    assert attr(document, :container, "style") == []
  end

  test "maps fluid onto the data-size hook", %{wrapper: wrapper} do
    document = render(wrapper, :fluid)

    assert attr(document, :container, "data-size") == ["fluid"]
  end

  test "converts a numeric size from pixels to rem via the style input", %{wrapper: wrapper} do
    document = render(wrapper, :numeric)

    assert attr(document, :container, "data-size") == []
    assert style_var(document, ~s([data-element="container"]), "--fl-container-size") == "45rem"
  end

  test "writes breakpoint overrides from a size map", %{wrapper: wrapper} do
    document = render(wrapper, :responsive)

    assert attr(document, :container, "data-size") == ["sm"]

    assert style_var(document, ~s([data-element="container"]), "--fl-container-size-md") ==
             "var(--fl-container-xl)"
  end

  test "forwards as, class, and rest attributes", %{wrapper: wrapper} do
    document = render(wrapper, :as_section)

    assert LazyHTML.tag(root(document, :container)) == ["section"]
    assert attr(document, :container, "data-size") == ["lg"]
    assert attr(document, :container, "class") == ["custom"]
    assert attr(document, :container, "aria-label") == ["Main"]
  end
end
