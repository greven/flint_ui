defmodule FlintUI.Styled.ItemTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:item, ~S'''
      def defaults(assigns) do
        ~H"""
        <.item variant="soft">Item 1</.item>
        """
      end

      def outline_off(assigns) do
        ~H"""
        <.item variant="soft" outline={false} size="sm">Item 1</.item>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the item hooks and defaults", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :item, "data-variant") == ["soft"]
    assert attr(document, :item, "data-size") == ["md"]
    assert attr(document, :item, "data-outline") == [""]
  end

  test "maps outline and size onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :outline_off)

    assert attr(document, :item, "data-outline") == []
    assert attr(document, :item, "data-size") == ["sm"]
  end
end
