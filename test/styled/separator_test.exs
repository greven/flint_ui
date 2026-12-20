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

      def bled(assigns) do
        ~H"""
        <.separator bleed />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "does not bleed by default", %{wrapper: wrapper} do
    document = render(wrapper, :plain)

    assert attr(document, :separator, "data-bleed") == []
  end

  test "maps bleed onto the root hook", %{wrapper: wrapper} do
    document = render(wrapper, :bled)

    assert attr(document, :separator, "data-bleed") == [""]
  end
end
