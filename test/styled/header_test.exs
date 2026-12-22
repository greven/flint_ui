defmodule FlintUI.Styled.HeaderTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:header, ~S'''
      def defaults(assigns) do
        ~H"""
        <.header id="site-header">
          <:brand>Acme</:brand>
          <:nav><a href="/">Home</a></:nav>
          <:actions><button type="button">Sign in</button></:actions>
        </.header>
        """
      end

      def styled(assigns) do
        ~H"""
        <.header
          id="site-header"
          sticky={false}
          surface="strong"
          outline={false}
          blur
          nav_position="start"
          toggle_position="start"
          collapse="always"
          container
        >
          <:brand>Acme</:brand>
          <:nav><a href="/">Home</a></:nav>
        </.header>
        """
      end

      def custom_toggle_icon(assigns) do
        ~H"""
        <.header id="site-header" toggle_icon="lucide-menu" toggle_icon_open="lucide-x">
          <:nav><a href="/">Home</a></:nav>
        </.header>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default styled props onto the header root", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :header, "data-header") == [""]
    assert attr(document, :header, "data-sticky") == [""]
    assert attr(document, :header, "data-surface") == ["solid"]
    assert attr(document, :header, "data-outline") == [""]
    assert attr(document, :header, "data-blur") == []
    assert attr(document, :header, "data-nav-position") == ["center"]
    assert attr(document, :header, "data-collapse") == ["lg"]
    assert attr(document, :header, "data-container") == []
  end

  test "maps styled prop overrides onto the header root", %{wrapper: wrapper} do
    document = render(wrapper, :styled)

    assert attr(document, :header, "data-sticky") == []
    assert attr(document, :header, "data-surface") == ["strong"]
    assert attr(document, :header, "data-outline") == []
    assert attr(document, :header, "data-blur") == [""]
    assert attr(document, :header, "data-nav-position") == ["start"]
    assert attr(document, :header, "data-collapse") == ["always"]
    assert attr(document, :header, "data-container") == [""]
  end

  test "renders custom toggle icons when toggle_icon is set", %{wrapper: wrapper} do
    document = render(wrapper, :custom_toggle_icon)

    toggle = part(document, "toggle")
    closed = LazyHTML.query(toggle, ~s([data-toggle-icon="closed"]))
    open = LazyHTML.query(toggle, ~s([data-toggle-icon="open"]))

    assert LazyHTML.attribute(closed, "class") == ["lucide-menu"]
    assert LazyHTML.attribute(open, "class") == ["lucide-x"]
  end

  test "forwards region slots to the headless wrapper", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert part(document, "brand") |> LazyHTML.text() |> String.trim() == "Acme"
    assert part(document, "nav") |> LazyHTML.text() |> String.trim() == "Home"
    assert part(document, "actions") |> LazyHTML.text() |> String.trim() == "Sign in"
  end
end
