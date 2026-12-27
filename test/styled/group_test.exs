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
        <.group label="Actions" surface="soft" spacing="sm" radius="lg">
          <button data-control>Save</button>
        </.group>
        """
      end

      def pilled(assigns) do
        ~H"""
        <.group label="Actions" surface="solid" pill>
          <button data-control>Save</button>
        </.group>
        """
      end

      def fitted(assigns) do
        ~H"""
        <.group label="Actions" surface="solid" spacing="sm" fit>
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
    assert attr(document, :group, "data-spacing") == ["md"]
    assert attr(document, :group, "data-radius") == ["md"]
    assert attr(document, :group, "data-pill") == []
    assert attr(document, :group, "data-fit") == []
  end

  test "maps surface, spacing, and radius onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :surfaced)

    assert attr(document, :group, "data-surface") == ["soft"]
    assert attr(document, :group, "data-spacing") == ["sm"]
    assert attr(document, :group, "data-radius") == ["lg"]
    assert attr(document, :group, "data-pill") == []
    assert attr(document, :group, "data-fit") == []
  end

  test "maps pill onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :pilled)

    assert attr(document, :group, "data-surface") == ["solid"]
    assert attr(document, :group, "data-pill") == [""]
    assert attr(document, :group, "data-radius") == ["md"]
    assert attr(document, :group, "data-fit") == []
  end

  test "maps fit onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :fitted)

    assert attr(document, :group, "data-surface") == ["solid"]
    assert attr(document, :group, "data-spacing") == ["sm"]
    assert attr(document, :group, "data-fit") == [""]
    assert attr(document, :group, "data-pill") == []
  end
end
