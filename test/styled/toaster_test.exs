defmodule FlintUI.Styled.ToasterTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:toaster, ~S'''
      def defaults(assigns) do
        ~H"""
        <.toaster id="notices" />
        """
      end

      def positioned(assigns) do
        ~H"""
        <.toaster
          id="notices"
          position="bottom-start"
          offset={24}
          width="28rem"
          max={2}
          pause_on_hover={false}
        />
        """
      end

      def stacked_off(assigns) do
        ~H"""
        <.toaster id="notices" stack={false} />
        """
      end

      def flash(assigns) do
        assigns = assign(assigns, :flash, %{"info" => "Saved"})

        ~H"""
        <.toaster id="notices" flash={@flash} />
        """
      end

      def slot(assigns) do
        ~H"""
        <.toaster id="notices">
          <FlintUI.Base.toast id="custom" intent="success">Custom</FlintUI.Base.toast>
        </.toaster>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default props and mounts the client hook", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, "toaster", "data-position") == ["top-end"]
    assert attr(document, "toaster", "phx-hook") == ["FlintUI.Toaster"]
    assert attr(document, "toaster", "role") == ["region"]
    assert attr(document, "toaster", "data-stack") == [""]
  end

  test "maps position, max, and pause_on_hover onto the hooks", %{wrapper: wrapper} do
    document = render(wrapper, :positioned)

    assert attr(document, "toaster", "data-position") == ["bottom-start"]
    assert attr(document, "toaster", "data-max") == ["2"]
    assert attr(document, "toaster", "data-pause-on-hover") == []

    assert style_var(document, ~s([data-element="toaster"]), "--fl-toaster-offset") == "24px"
    assert style_var(document, ~s([data-element="toaster"]), "--fl-toaster-width") == "28rem"
  end

  test "stacking can be turned off", %{wrapper: wrapper} do
    document = render(wrapper, :stacked_off)

    assert attr(document, "toaster", "data-stack") == []
  end

  test "flash entries render as toasts", %{wrapper: wrapper} do
    document = render(wrapper, :flash)

    assert Enum.count(root(document, "toast")) == 1
    assert LazyHTML.text(root(document, "toast")) =~ "Saved"
  end

  test "the inner block is forwarded", %{wrapper: wrapper} do
    document = render(wrapper, :slot)

    assert LazyHTML.query(document, "#custom") != []
  end
end
