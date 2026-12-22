defmodule FlintUI.Styled.ScrollAreaTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:scroll_area, ~S'''
      def defaults(assigns) do
        ~H"""
        <.scroll_area id="test">
          <p>Content</p>
        </.scroll_area>
        """
      end

      def variant(assigns) do
        ~H"""
        <.scroll_area
          id="test"
          orientation="both"
          visibility="scroll"
          size="lg"
          color="primary"
          fade
        >
          <p>Content</p>
        </.scroll_area>
        """
      end

      def raw_color(assigns) do
        ~H"""
        <.scroll_area id="test" color="#ff0000">
          <p>Content</p>
        </.scroll_area>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the default styled hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :scroll_area, "data-scroll_area") == [""]
    assert attr(document, :scroll_area, "data-orientation") == ["vertical"]
    assert attr(document, :scroll_area, "data-visibility") == ["hover"]
    assert attr(document, :scroll_area, "data-size") == ["md"]
    assert attr(document, :scroll_area, "data-color") == ["neutral"]
    assert attr(document, :scroll_area, "data-fade") == []
  end

  test "maps orientation, visibility, size, color, and fade", %{wrapper: wrapper} do
    document = render(wrapper, :variant)

    assert attr(document, :scroll_area, "data-orientation") == ["both"]
    assert attr(document, :scroll_area, "data-visibility") == ["scroll"]
    assert attr(document, :scroll_area, "data-size") == ["lg"]
    assert attr(document, :scroll_area, "data-color") == ["primary"]
    assert attr(document, :scroll_area, "data-fade") == [""]
  end

  test "writes a raw color to the public input", %{wrapper: wrapper} do
    document = render(wrapper, :raw_color)

    assert attr(document, :scroll_area, "data-color") == []

    assert attr(document, :scroll_area, "style")
           |> Enum.join(" ")
           |> String.contains?("--fl-scroll-area-thumb: #ff0000")
  end

  test "renders the viewport and scrollbar parts", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert count_part(document, "viewport") == 1
    assert count_part(document, "content") == 1
    assert count_part(document, "scrollbar") == 2
    assert count_part(document, "thumb") == 2
  end
end
