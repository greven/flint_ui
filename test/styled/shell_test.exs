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

      def interactive(assigns) do
        ~H"""
        <.shell id="app" sidebar_resizable aside_resizable sidebar_collapsed>
          <:sidebar>Nav</:sidebar>
          <:aside>Aside</:aside>
          Main
        </.shell>
        """
      end

      def close_override(assigns) do
        ~H"""
        <.shell id="app" show_close>
          <:sidebar>Nav</:sidebar>
          <:sidebar_close><span data-test="custom-close">x</span></:sidebar_close>
          Main
        </.shell>
        """
      end

      def with_close(assigns) do
        ~H"""
        <.shell id="app" show_close>
          <:sidebar>Nav</:sidebar>
          Main
        </.shell>
        """
      end

      def push(assigns) do
        ~H"""
        <.shell id="app" collapse_mode="push">
          <:sidebar>Nav</:sidebar>
          Main
        </.shell>
        """
      end

      def mini(assigns) do
        ~H"""
        <.shell id="app" collapse_mode="mini">
          <:sidebar>Nav</:sidebar>
          Main
        </.shell>
        """
      end

      def rail_regions(assigns) do
        ~H"""
        <.shell id="app">
          <:sidebar_header>Brand</:sidebar_header>
          <:sidebar>Nav</:sidebar>
          <:sidebar_footer>User</:sidebar_footer>
          <:aside_header>Filters</:aside_header>
          <:aside>Aside</:aside>
          <:aside_footer>Summary</:aside_footer>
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
    assert attr(document, :shell, "data-collapse-mode") == ["overlay"]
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

  test "maps the interactive props onto hooks and handle parts", %{wrapper: wrapper} do
    document = render(wrapper, :interactive)

    assert attr(document, :shell, "data-sidebar-collapsed") == [""]
    assert attr(document, :shell, "phx-hook") == ["FlintUI.Shell"]
    assert count_part(document, "sidebar-resize-handle") == 1
    assert count_part(document, "aside-resize-handle") == 1
  end

  test "renders no resize handles by default", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert count_part(document, "sidebar-resize-handle") == 0
    assert count_part(document, "aside-resize-handle") == 0
    assert attr(document, :shell, "data-sidebar-collapsed") == []
  end

  test "renders the themed close icon only when show_close is set", %{
    wrapper: wrapper
  } do
    close = ~s([data-part="sidebar"] [data-element="close_button"])

    # Default: no close button — the header toggle, backdrop, and Escape close the drawer.
    document = render(wrapper, :defaults)
    assert FlintUI.TestDOM.empty?(document, close)

    document = render(wrapper, :with_close)
    assert FlintUI.TestDOM.count(document, ~s(#{close} [data-element="icon"].fl-icon-close)) == 1
    assert FlintUI.TestDOM.empty?(document, ~s(#{close} [data-part="close-icon"]))

    document = render(wrapper, :close_override)
    assert FlintUI.TestDOM.count(document, ~s(#{close} [data-test="custom-close"])) == 1
    assert FlintUI.TestDOM.empty?(document, ~s(#{close} [data-element="icon"]))
  end

  test "collapse_mode push renders the hook and a non-modal sidebar drawer", %{wrapper: wrapper} do
    sidebar = ~s([data-element="drawer"][data-part="sidebar"])

    document = render(wrapper, :push)
    assert attr(document, :shell, "data-collapse-mode") == ["push"]
    assert FlintUI.TestDOM.attr(document, sidebar, "data-modal") == nil
    assert FlintUI.TestDOM.attr(document, sidebar, "data-collapse") == "lg"

    document = render(wrapper, :defaults)
    assert FlintUI.TestDOM.attr(document, sidebar, "data-modal") == ""
  end

  test "collapse_mode mini renders the hook and a non-modal sidebar drawer", %{wrapper: wrapper} do
    sidebar = ~s([data-element="drawer"][data-part="sidebar"])

    document = render(wrapper, :mini)
    assert attr(document, :shell, "data-collapse-mode") == ["mini"]
    assert FlintUI.TestDOM.attr(document, sidebar, "data-modal") == nil
    assert FlintUI.TestDOM.attr(document, sidebar, "data-collapse") == "lg"
  end

  test "passes the rail header and footer slots through to the base", %{wrapper: wrapper} do
    document = render(wrapper, :rail_regions)

    assert attr(document, :shell, "data-sidebar-header") == [""]
    assert attr(document, :shell, "data-sidebar-footer") == [""]
    assert attr(document, :shell, "data-aside-header") == [""]
    assert attr(document, :shell, "data-aside-footer") == [""]

    sidebar = ~s([data-part="sidebar"])
    assert FlintUI.TestDOM.text(document, ~s(#{sidebar} [data-part="header"])) == "Brand"
    assert FlintUI.TestDOM.text(document, ~s(#{sidebar} [data-part="footer"])) == "User"

    aside = ~s([data-part="aside"])
    assert FlintUI.TestDOM.text(document, ~s(#{aside} > [data-part="aside-header"])) == "Filters"
    assert FlintUI.TestDOM.text(document, ~s(#{aside} > [data-part="aside-body"])) == "Aside"
    assert FlintUI.TestDOM.text(document, ~s(#{aside} > [data-part="aside-footer"])) == "Summary"

    # Without the slots the hooks stay absent.
    default = render(wrapper, :defaults)
    assert attr(default, :shell, "data-sidebar-header") == []
    assert attr(default, :shell, "data-aside-header") == []
    assert attr(default, :shell, "data-aside-footer") == []
  end
end
