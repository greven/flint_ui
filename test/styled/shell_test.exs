defmodule FlintUI.Styled.ShellTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:shell, ~S'''
      def defaults(assigns) do
        ~H"""
        <.shell id="app">
          <:sidebar>Nav</:sidebar>
          <:aside>Aside</:aside>
          Main
        </.shell>
        """
      end

      def customized(assigns) do
        ~H"""
        <.shell
          id="app"
          layout="app"
          sidebar_position="end"
          sidebar_size="sm"
          aside_size="lg"
          gap="md"
          surface="soft"
          sidebar_surface="soft"
          aside_surface="strong"
          footer_surface="transparent"
          footer_position="column"
          inset="body"
          dividers={false}
          outline={false}
          collapse="always"
          container
        >
          <:sidebar>Nav</:sidebar>
          <:aside>Aside</:aside>
          Main
        </.shell>
        """
      end

      def numeric_sidebar(assigns) do
        ~H"""
        <.shell id="app" sidebar_size={320}>
          <:sidebar>Nav</:sidebar>
          Main
        </.shell>
        """
      end

      def no_sidebar(assigns) do
        ~H"""
        <.shell id="app">
          <:aside>Aside</:aside>
          Main
        </.shell>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default hooks on the root", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :shell, "data-shell") == [""]
    assert attr(document, :shell, "data-layout") == ["page"]
    assert attr(document, :shell, "data-sidebar-size") == ["md"]
    assert attr(document, :shell, "data-aside-size") == ["md"]
    assert attr(document, :shell, "data-gap") == ["none"]
    assert attr(document, :shell, "data-surface") == ["solid"]
    assert attr(document, :shell, "data-sidebar-surface") == ["solid"]
    assert attr(document, :shell, "data-aside-surface") == ["soft"]
    assert attr(document, :shell, "data-footer-surface") == ["solid"]
    assert attr(document, :shell, "data-footer-position") == ["full"]
    assert attr(document, :shell, "data-dividers") == [""]
    assert attr(document, :shell, "data-outline") == [""]
    assert attr(document, :shell, "data-inset") == []
    assert attr(document, :shell, "data-container") == []
    assert attr(document, :shell, "data-sidebar") == [""]
    assert attr(document, :shell, "data-aside") == [""]
    assert attr(document, :shell, "data-sidebar-position") == ["start"]
    assert attr(document, :shell, "data-collapse") == ["lg"]
  end

  test "maps custom props onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :customized)

    assert attr(document, :shell, "data-layout") == ["app"]
    assert attr(document, :shell, "data-sidebar-position") == ["end"]
    assert attr(document, :shell, "data-sidebar-size") == ["sm"]
    assert attr(document, :shell, "data-aside-size") == ["lg"]
    assert attr(document, :shell, "data-gap") == ["md"]
    assert attr(document, :shell, "data-surface") == ["soft"]
    assert attr(document, :shell, "data-sidebar-surface") == ["soft"]
    assert attr(document, :shell, "data-aside-surface") == ["strong"]
    assert attr(document, :shell, "data-footer-surface") == ["transparent"]
    assert attr(document, :shell, "data-footer-position") == ["column"]
    assert attr(document, :shell, "data-inset") == ["body"]
    assert attr(document, :shell, "data-dividers") == []
    assert attr(document, :shell, "data-outline") == []
    assert attr(document, :shell, "data-collapse") == ["always"]
    assert attr(document, :shell, "data-container") == [""]
  end

  test "converts a numeric sidebar_size to a rem custom property", %{wrapper: wrapper} do
    document = render(wrapper, :numeric_sidebar)

    assert attr(document, :shell, "data-sidebar-size") == []

    assert style_vars(document, ~s([data-element="shell"]))["--fl-shell-sidebar-size"] ==
             "20rem"
  end

  test "omits the sidebar hook when no sidebar slot is given", %{wrapper: wrapper} do
    document = render(wrapper, :no_sidebar)

    assert attr(document, :shell, "data-sidebar") == []
    assert attr(document, :shell, "data-aside") == [""]
  end
end
