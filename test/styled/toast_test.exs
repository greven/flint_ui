defmodule FlintUI.Styled.ToastTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:toast, ~S'''
      def defaults(assigns) do
        ~H"""
        <.toast id="saved" intent="success" title="Saved">All good.</.toast>
        """
      end

      def color_override(assigns) do
        ~H"""
        <.toast id="saved" variant="solid" intent="danger" color="info">Overridden.</.toast>
        """
      end

      def loading(assigns) do
        ~H"""
        <.toast id="export" intent="loading">Exporting…</.toast>
        """
      end

      def icon_behavior(assigns) do
        ~H"""
        <div>
          <.toast id="surface" variant="surface">Surface.</.toast>
          <.toast id="soft" variant="soft">Soft.</.toast>
          <.toast id="hidden" variant="soft" show_icon={false}>Hidden.</.toast>
          <.toast id="forced" variant="surface" show_icon>Forced.</.toast>
        </div>
        """
      end

      def slots(assigns) do
        ~H"""
        <.toast id="deleted" intent="info">
          Deleted.
          <:actions><button type="button" id="undo">Undo</button></:actions>
          <:close><span id="custom-close">x</span></:close>
        </.toast>
        """
      end

      def timed(assigns) do
        ~H"""
        <.toast id="timed" intent="info" duration={4_000} timer_bar title="Closing">
          Timed.
        </.toast>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default props onto the hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, "toast", "data-variant") == ["surface"]
    assert attr(document, "toast", "data-color") == ["success"]
    assert attr(document, "toast", "data-spacing") == ["md"]
    assert attr(document, "toast", "data-shadow") == [""]
    assert attr(document, "toast", "role") == ["status"]
    assert LazyHTML.text(part(document, "body")) =~ "All good."
  end

  test "color overrides the intent tone", %{wrapper: wrapper} do
    document = render(wrapper, :color_override)

    assert attr(document, "toast", "data-color") == ["info"]
    assert attr(document, "toast", "data-variant") == ["solid"]
  end

  test "loading intent sets aria-busy and uses the info tone", %{wrapper: wrapper} do
    document = render(wrapper, :loading)

    assert attr(document, "toast", "data-intent") == ["loading"]
    assert attr(document, "toast", "data-color") == ["info"]
    assert attr(document, "toast", "aria-busy") == ["true"]
  end

  test "icon auto behavior follows the variant and show_icon override", %{wrapper: wrapper} do
    document = render(wrapper, :icon_behavior)

    assert count_part(LazyHTML.query(document, "#surface"), "icon") == 0
    assert count_part(LazyHTML.query(document, "#soft"), "icon") == 1
    assert count_part(LazyHTML.query(document, "#hidden"), "icon") == 0
    assert count_part(LazyHTML.query(document, "#forced"), "icon") == 1
  end

  test "forwards actions and close slots", %{wrapper: wrapper} do
    document = render(wrapper, :slots)

    assert LazyHTML.query(document, "#undo") != []
    assert LazyHTML.query(document, "#custom-close") != []
  end

  test "renders the timer bar for timed toasts", %{wrapper: wrapper} do
    document = render(wrapper, :timed)

    assert attr(document, "toast", "data-timer") == [""]
    assert count_part(document, "timer-fill") == 1
  end
end
