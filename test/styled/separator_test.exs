defmodule FlintUI.Styled.SeparatorTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:separator, ~S'''
      def plain(assigns) do
        ~H"""
        <.separator />
        """
      end

      def labelled(assigns) do
        ~H"""
        <.separator label="or" type="dashed" variant="strong" position="start" size="lg" color="primary" />
        """
      end

      def bled(assigns) do
        ~H"""
        <.separator bleed />
        """
      end

      def custom_size(assigns) do
        ~H"""
        <.separator size={4} />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default hooks", %{wrapper: wrapper} do
    document = render(wrapper, :plain)

    assert attr(document, :separator, "data-separator") == [""]
    assert attr(document, :separator, "data-type") == ["solid"]
    assert attr(document, :separator, "data-variant") == ["default"]
    assert attr(document, :separator, "data-position") == ["center"]
    assert attr(document, :separator, "data-size") == ["xs"]
    assert attr(document, :separator, "data-color") == ["neutral"]
    assert attr(document, :separator, "data-bleed") == []
    assert attr(document, :separator, "role") == ["separator"]
  end

  test "maps type, variant, position, size, and color onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :labelled)

    assert attr(document, :separator, "data-type") == ["dashed"]
    assert attr(document, :separator, "data-variant") == ["strong"]
    assert attr(document, :separator, "data-position") == ["start"]
    assert attr(document, :separator, "data-size") == ["lg"]
    assert attr(document, :separator, "data-color") == ["primary"]
    assert FlintUI.TestDOM.text(document, ~s([data-part="content"])) == "or"
  end

  test "maps bleed onto the root hook", %{wrapper: wrapper} do
    document = render(wrapper, :bled)

    assert attr(document, :separator, "data-bleed") == [""]
  end

  test "converts a numeric size to rem and omits the scale hook", %{wrapper: wrapper} do
    document = render(wrapper, :custom_size)

    assert attr(document, :separator, "data-size") == []

    assert style_vars(document, ~s([data-element="separator"])) == %{
             "--fl-separator-size" => "0.25rem"
           }
  end
end
