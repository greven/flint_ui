defmodule FlintUI.Styled.TabsTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:tabs, ~S'''
      def defaults(assigns) do
        ~H"""
        <.tabs id="account" value="profile" label="Account sections">
          <:tab value="profile">Profile</:tab>
          <:tab value="billing">Billing</:tab>
          <:panel value="profile">Profile content</:panel>
          <:panel value="billing">Billing content</:panel>
        </.tabs>
        """
      end

      def focusable_panel(assigns) do
        ~H"""
        <.tabs id="account" value="profile" label="Account sections">
          <:tab value="profile">Profile</:tab>
          <:panel value="profile" focusable>Profile content</:panel>
        </.tabs>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the tabs hooks and defaults", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :tabs, "data-variant") == ["outlined"]
    assert attr(document, :tabs, "data-size") == ["md"]
    assert count_part(document, "tab") == 2
    assert count_part(document, "panel") == 2
  end

  test "panels are not focusable by default", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert part_attr(document, "panel", "tabindex") == []
  end

  test "forwards the focusable panel attribute", %{wrapper: wrapper} do
    document = render(wrapper, :focusable_panel)

    assert part_attr(document, "panel", "tabindex") == ["0"]
  end
end
