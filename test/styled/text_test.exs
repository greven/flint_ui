defmodule FlintUI.Styled.TextTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:text, ~S'''
      def defaults(assigns) do
        ~H"""
        <.text>Body copy</.text>
        """
      end

      def customized(assigns) do
        ~H"""
        <.text as="span" size="xl" color="toned" weight="semibold" align="center" uppercase>
          Inline text
        </.text>
        """
      end

      def link(assigns) do
        ~H"""
        <.text href="/pricing">View pricing</.text>
        """
      end

      def external(assigns) do
        ~H"""
        <.text href="https://example.com" external>Example</.text>
        """
      end

      def truncate(assigns) do
        ~H"""
        <.text truncate>Truncated text</.text>
        """
      end

      def clamp(assigns) do
        ~H"""
        <.text line_clamp={2} truncate>Clamped text</.text>
        """
      end

      def raw_color(assigns) do
        ~H"""
        <.text color="#1D72FE">Raw color</.text>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders a paragraph with the styled marker and default hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :text)) == ["p"]
    assert attr(document, :text, "data-text") == [""]
    assert attr(document, :text, "data-typography") == [""]
    assert attr(document, :text, "data-size") == ["md"]
    assert attr(document, :text, "data-color") == ["default"]
    assert attr(document, :text, "data-weight") == ["normal"]
    assert attr(document, :text, "data-align") == ["start"]
    assert attr(document, :text, "data-truncate") == []
    assert attr(document, :text, "data-line-clamp") == []
    assert attr(document, :text, "data-uppercase") == []
    assert attr(document, :text, "data-external") == []
  end

  test "maps size, color, weight, align, and uppercase onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :customized)

    assert LazyHTML.tag(root(document, :text)) == ["span"]
    assert attr(document, :text, "data-size") == ["xl"]
    assert attr(document, :text, "data-color") == ["toned"]
    assert attr(document, :text, "data-weight") == ["semibold"]
    assert attr(document, :text, "data-align") == ["center"]
    assert attr(document, :text, "data-uppercase") == [""]
  end

  test "renders a link when href is set", %{wrapper: wrapper} do
    document = render(wrapper, :link)

    assert LazyHTML.tag(root(document, :text)) == ["a"]
    assert attr(document, :text, "href") == ["/pricing"]
    assert attr(document, :text, "data-external") == []
  end

  test "external links get the data-external hook and a trailing arrow", %{wrapper: wrapper} do
    document = render(wrapper, :external)

    assert LazyHTML.tag(root(document, :text)) == ["a"]
    assert attr(document, :text, "data-external") == [""]

    icon = LazyHTML.query(document, ~s([data-part="trailing"] [data-element="icon"]))
    assert LazyHTML.attribute(icon, "class") == ["fl-icon-external"]
    assert LazyHTML.attribute(icon, "aria-hidden") == ["true"]
  end

  test "truncate targets the root hook", %{wrapper: wrapper} do
    document = render(wrapper, :truncate)

    assert attr(document, :text, "data-truncate") == [""]
    assert attr(document, :text, "data-line-clamp") == []
  end

  test "line_clamp wins over truncate and writes the custom property", %{wrapper: wrapper} do
    document = render(wrapper, :clamp)

    assert attr(document, :text, "data-line-clamp") == ["2"]
    assert attr(document, :text, "data-truncate") == []
    assert style_vars(document, ~s([data-element="text"]))["--fl-text-line-clamp"] == "2"
  end

  test "writes a raw color to the typography input instead of a hook", %{wrapper: wrapper} do
    document = render(wrapper, :raw_color)

    assert attr(document, :text, "data-color") == []
    assert style_vars(document, ~s([data-element="text"]))["--fl-typography-color"] == "#1D72FE"
  end
end
