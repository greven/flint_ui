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
          attached
          fit
        >
          <:toggle value="light" aria_label="Light" />
          <:toggle value="dark" aria_label="Dark" />
        </.toggle_group>
        """
      end

      def variants(assigns) do
        ~H"""
        <.toggle_group
          label="Format"
          value="bold"
          variant="outline"
          active_variant="subtle"
          color="primary"
          active_color="success"
          square
        >
          <:toggle value="bold" aria_label="Bold" />
          <:toggle value="italic" aria_label="Italic" />
        </.toggle_group>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and leaves the group bare by default", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :toggle_group, "data-toggle_group") == [""]
    assert attr(document, :toggle_group, "data-surface") == []
    assert attr(document, :toggle_group, "data-attached") == []
    assert attr(document, :toggle_group, "data-size") == ["md"]
    assert attr(document, :toggle_group, "data-radius") == ["md"]
    assert attr(document, :toggle_group, "data-pill") == []
    assert attr(document, :toggle_group, "data-fit") == []
  end

  test "maps surface, size, radius, pill, attached, and fit onto the group root", %{
    wrapper: wrapper
  } do
    document = render(wrapper, :surface)

    assert attr(document, :toggle_group, "data-surface") == ["soft"]
    assert attr(document, :toggle_group, "data-size") == ["sm"]
    assert attr(document, :toggle_group, "data-radius") == ["lg"]
    assert attr(document, :toggle_group, "data-pill") == [""]
    assert attr(document, :toggle_group, "data-attached") == [""]
    assert attr(document, :toggle_group, "data-fit") == [""]
  end

  test "forwards variant, color, and square to every option", %{wrapper: wrapper} do
    document = render(wrapper, :variants)
    items = LazyHTML.query(document, ~s([data-part="item"]))

    assert Enum.count(items) == 2

    for item <- items do
      assert LazyHTML.attribute(item, "data-control") == [""]
      assert LazyHTML.attribute(item, "data-variant") == ["outline"]
      assert LazyHTML.attribute(item, "data-active-variant") == ["subtle"]
      assert LazyHTML.attribute(item, "data-color") == ["primary"]
      assert LazyHTML.attribute(item, "data-active-color") == ["success"]
      assert LazyHTML.attribute(item, "data-square") == [""]
    end
  end

  test "marks the selected option with data-state", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    selected = LazyHTML.query(document, ~s([data-part="item"][data-state="on"]))
    assert LazyHTML.attribute(selected, "data-value") == ["light"]
  end
end
