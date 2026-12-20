defmodule FlintUI.Styled.GroupTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:group, ~S'''
      def bare(assigns) do
        ~H"""
        <.group label="Actions">
          <button data-control>Save</button>
        </.group>
        """
      end

      def surfaced(assigns) do
        ~H"""
        <.group label="Actions" surface="soft" size="sm" radius="lg">
          <button data-control>Save</button>
        </.group>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "leaves the group bare by default", %{wrapper: wrapper} do
    document = render(wrapper, :bare)

    assert attr(document, :group, "data-surface") == []
    assert attr(document, :group, "data-size") == ["md"]
    assert attr(document, :group, "data-radius") == ["md"]
  end

  test "maps surface, size, and radius onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :surfaced)

    assert attr(document, :group, "data-surface") == ["soft"]
    assert attr(document, :group, "data-size") == ["sm"]
    assert attr(document, :group, "data-radius") == ["lg"]
  end
end
