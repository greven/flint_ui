defmodule FlintUI.Styled.MenuMarkTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:menu_mark, ~S'''
      def defaults(assigns) do
        ~H"""
        <.menu_mark />
        """
      end

      def composing(assigns) do
        ~H"""
        <.menu_mark id="mark" class="custom" data-state="open" data-part="toggle-icon" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled mark and three equal bars", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :menu_mark)) == ["span"]
    assert attr(document, :menu_mark, "data-menu_mark") == [""]
    assert attr(document, :menu_mark, "aria-hidden") == ["true"]

    bars = LazyHTML.query(root(document, :menu_mark), ~s([data-part="bar"]))
    assert LazyHTML.attribute(bars, "height") == ["2", "2", "2"]
  end

  test "forwards state, part, class, and global attributes", %{wrapper: wrapper} do
    document = render(wrapper, :composing)

    assert attr(document, :menu_mark, "data-state") == ["open"]
    assert attr(document, :menu_mark, "data-part") == ["toggle-icon"]
    assert attr(document, :menu_mark, "id") == ["mark"]
    assert attr(document, :menu_mark, "class") == ["custom"]
  end
end
