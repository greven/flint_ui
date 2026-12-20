defmodule FlintUI.Styled.ToggleGroupTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:toggle_group, ~S'''
      def defaults(assigns) do
        ~H"""
        <.toggle_group label="Color scheme" value="light">
          <:toggle value="light" aria_label="Light" />
          <:toggle value="dark" aria_label="Dark" />
        </.toggle_group>
        """
      end

      def surface(assigns) do
        ~H"""
        <.toggle_group
          label="Color scheme"
          value="dark"
          surface="soft"
          size="sm"
          radius="lg"
          pill
        >
          <:toggle value="light" aria_label="Light" />
          <:toggle value="dark" aria_label="Dark" />
        </.toggle_group>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "leaves the group bare by default", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :toggle_group, "data-surface") == []
    assert attr(document, :toggle_group, "data-size") == ["md"]
    assert attr(document, :toggle_group, "data-radius") == ["md"]
  end

  test "maps the surface and shared control hooks onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :surface)

    assert attr(document, :toggle_group, "data-surface") == ["soft"]
    assert attr(document, :toggle_group, "data-size") == ["sm"]
    assert attr(document, :toggle_group, "data-radius") == ["lg"]
    assert attr(document, :toggle_group, "data-pill") == [""]
  end
end
