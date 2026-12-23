defmodule FlintUI.Styled.DropdownTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:dropdown, ~S'''
      def defaults(assigns) do
        ~H"""
        <.dropdown id="menu" label="Actions">
          <FlintUI.Base.dropdown_item>Settings</FlintUI.Base.dropdown_item>
        </.dropdown>
        """
      end

      def configured(assigns) do
        ~H"""
        <.dropdown
          id="menu"
          label="Actions"
          placement="top"
          align="end"
          offset={12}
          arrow
          open_on_hover
          class="extra"
          data-role="test"
        >
          <FlintUI.Base.dropdown_item>Settings</FlintUI.Base.dropdown_item>
          <:submenu id="more">
            <FlintUI.Base.dropdown_item>Documentation</FlintUI.Base.dropdown_item>
          </:submenu>
          <FlintUI.Base.dropdown_sub menu="more">More</FlintUI.Base.dropdown_sub>
        </.dropdown>
        """
      end

      def custom_trigger(assigns) do
        ~H"""
        <.dropdown id="menu">
          <:trigger :let={attrs}>
            <button {attrs} class="trigger-extra">Custom</button>
          </:trigger>
          <FlintUI.Base.dropdown_item>Settings</FlintUI.Base.dropdown_item>
        </.dropdown>
        """
      end

      def generated(assigns) do
        ~H"""
        <.dropdown label="Actions">
          <FlintUI.Base.dropdown_item>Settings</FlintUI.Base.dropdown_item>
        </.dropdown>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "adds the presence hook and forwards the base attributes", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :dropdown, "data-dropdown") == [""]
    assert attr(document, :dropdown, "data-element") == ["dropdown"]
    assert attr(document, :dropdown, "data-placement") == ["bottom"]
    assert attr(document, :dropdown, "data-align") == ["start"]

    assert part(document, "content") |> LazyHTML.text() =~ "Settings"
  end

  test "forwards the configured positioning and hover options", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    assert attr(document, :dropdown, "data-placement") == ["top"]
    assert attr(document, :dropdown, "data-align") == ["end"]
    assert attr(document, :dropdown, "data-offset") == ["12"]
    assert attr(document, :dropdown, "data-open-on-hover") == [""]
    assert attr(document, :dropdown, "class") == ["extra"]
    assert attr(document, :dropdown, "data-role") == ["test"]
    assert count_part(document, "arrow") == 1
  end

  test "forwards the submenu slot", %{wrapper: wrapper} do
    document = render(wrapper, :configured)
    submenu = part(document, "submenu")

    assert LazyHTML.attribute(submenu, "id") == ["more"]
    assert LazyHTML.attribute(submenu, "role") == ["menu"]
    assert LazyHTML.text(submenu) =~ "Documentation"
    assert part(document, "submenu-trigger") |> LazyHTML.text() =~ "More"
  end

  test "forwards the conditional trigger slot", %{wrapper: wrapper} do
    document = render(wrapper, :custom_trigger)
    trigger = part(document, "trigger")

    assert LazyHTML.text(trigger) |> String.trim() == "Custom"
    assert LazyHTML.attribute(trigger, "class") == ["trigger-extra"]
    assert LazyHTML.attribute(trigger, "aria-haspopup") == ["menu"]
  end

  test "generates an id when none is given", %{wrapper: wrapper} do
    document = render(wrapper, :generated)
    [id] = attr(document, :dropdown, "id")

    assert id =~ ~r/^fl-dropdown-/
    assert part_attr(document, "content", "id") == ["#{id}-content"]
  end
end
