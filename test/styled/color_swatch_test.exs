defmodule FlintUI.Styled.ColorSwatchTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:color_swatch, ~S'''
      def plain(assigns) do
        ~H"""
        <.color_swatch color="#1D72FE" />
        """
      end

      def shaped(assigns) do
        ~H"""
        <.color_swatch color="#1D72FE" size="lg" radius="full" bordered />
        """
      end

      def copyable(assigns) do
        ~H"""
        <.color_swatch color="#1D72FE" copy />
        """
      end

      def with_tooltip(assigns) do
        ~H"""
        <.color_swatch color="#1D72FE" tooltip />
        """
      end

      def with_tooltip_placement(assigns) do
        ~H"""
        <.color_swatch color="#1D72FE" tooltip="right" />
        """
      end

      def tooltip_without_value(assigns) do
        ~H"""
        <.color_swatch tooltip />
        """
      end

      def with_content(assigns) do
        ~H"""
        <.color_swatch color="#1D72FE">
          <span data-test="content">Blue</span>
        </.color_swatch>
        """
      end

      def numeric_size(assigns) do
        ~H"""
        <.color_swatch color="#1D72FE" size={40} />
        """
      end

      def numeric_string_size(assigns) do
        ~H"""
        <.color_swatch color="#1D72FE" size="24" />
        """
      end

      def numeric_size_with_style(assigns) do
        ~H"""
        <.color_swatch color="#1D72FE" size={40} style="margin: 1rem" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default size and radius onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :plain)

    assert attr(document, :color_swatch, "data-size") == ["md"]
    assert attr(document, :color_swatch, "data-radius") == ["md"]
    assert attr(document, :color_swatch, "data-bordered") == []
  end

  test "maps size, radius, and bordered onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :shaped)

    assert attr(document, :color_swatch, "data-size") == ["lg"]
    assert attr(document, :color_swatch, "data-radius") == ["full"]
    assert attr(document, :color_swatch, "data-bordered") == [""]
  end

  test "forwards the color to the headless component", %{wrapper: wrapper} do
    document = render(wrapper, :plain)

    assert style_var(document, ~s([data-element="color_swatch"]), "--fl-color-swatch-color") ==
             "#1D72FE"
  end

  test "forwards copy to the headless component", %{wrapper: wrapper} do
    document = render(wrapper, :copyable)

    assert attr(document, :color_swatch, "data-copy") == [""]
    assert attr(document, :color_swatch, "data-copy-value") == ["#1D72FE"]
  end

  test "renders the inner block inside the swatch", %{wrapper: wrapper} do
    document = render(wrapper, :with_content)

    assert count_part(document, "root") == 1
    assert FlintUI.TestDOM.count(document, ~s([data-test="content"])) == 1
  end

  test "wraps the swatch in a tooltip showing the value", %{wrapper: wrapper} do
    document = render(wrapper, :with_tooltip)

    assert FlintUI.TestDOM.count(document, ~s([data-element="tooltip"])) == 1
    assert attr(document, :tooltip, "data-placement") == ["top"]
    assert FlintUI.TestDOM.text(document, ~s([data-part="content"])) =~ "#1D72FE"
  end

  test "tooltip accepts a placement", %{wrapper: wrapper} do
    document = render(wrapper, :with_tooltip_placement)

    assert attr(document, :tooltip, "data-placement") == ["right"]
  end

  test "skips the tooltip when there is no value to show", %{wrapper: wrapper} do
    document = render(wrapper, :tooltip_without_value)

    assert FlintUI.TestDOM.empty?(document, ~s([data-element="tooltip"]))
    assert attr(document, :color_swatch, "data-size") == ["md"]
  end

  test "a numeric size writes the size input inline and omits the data hook", %{wrapper: wrapper} do
    document = render(wrapper, :numeric_size)

    assert attr(document, :color_swatch, "data-size") == []

    assert style_var(document, ~s([data-element="color_swatch"]), "--fl-color-swatch-size") ==
             "2.5rem"
  end

  test "a numeric string size converts pixels to rem", %{wrapper: wrapper} do
    document = render(wrapper, :numeric_string_size)

    assert attr(document, :color_swatch, "data-size") == []

    assert style_var(document, ~s([data-element="color_swatch"]), "--fl-color-swatch-size") ==
             "1.5rem"
  end

  test "a caller style is kept after the numeric size declaration", %{wrapper: wrapper} do
    document = render(wrapper, :numeric_size_with_style)

    style = style_vars(document, ~s([data-element="color_swatch"]))

    assert style["--fl-color-swatch-size"] == "2.5rem"
    assert style["margin"] == "1rem"
  end
end
