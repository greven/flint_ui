defmodule FlintUI.Styled.ShellTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:shell, ~S'''
      def defaults(assigns) do
        ~H"""
        <.shell id="app-shell">
          <:banner><p>Banner</p></:banner>
          <:header><p>Header</p></:header>
          <:sidebar><p>Sidebar</p></:sidebar>
          <:aside><p>Aside</p></:aside>
          <p>Main</p>
          <:footer><p>Footer</p></:footer>
        </.shell>
        """
      end

      def props(assigns) do
        ~H"""
        <.shell
          id="app-shell"
          layout="app"
          sidebar_position="end"
          sidebar_size="sm"
          aside_size="lg"
          gap="none"
          surface="soft"
          sidebar_surface="transparent"
          aside_surface="strong"
          inset
          dividers={false}
          outline={false}
          collapse="always"
          main_as="div"
          skip={false}
          class="custom"
          data-testid="shell"
        >
          <:sidebar>Sidebar</:sidebar>
          <:aside>Aside</:aside>
          Main
        </.shell>
        """
      end

      def no_sidebar(assigns) do
        ~H"""
        <.shell id="app-shell">
          <:aside>Aside</:aside>
          Main
        </.shell>
        """
      end

      def no_aside(assigns) do
        ~H"""
        <.shell id="app-shell">
          <:sidebar>Sidebar</:sidebar>
          Main
        </.shell>
        """
      end

      def slot_classes(assigns) do
        ~H"""
        <.shell id="app-shell">
          <:banner class="banner-class">Banner</:banner>
          <:header class="header-class">Header</:header>
          <:sidebar class="sidebar-class">Sidebar</:sidebar>
          <:aside class="aside-class">Aside</:aside>
          Main
          <:footer class="footer-class">Footer</:footer>
        </.shell>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default shell hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :shell, "data-shell") == [""]
    assert attr(document, :shell, "data-layout") == ["page"]
    assert attr(document, :shell, "data-sidebar-size") == ["md"]
    assert attr(document, :shell, "data-aside-size") == ["md"]
    assert attr(document, :shell, "data-gap") == ["none"]
    assert attr(document, :shell, "data-surface") == ["solid"]
    assert attr(document, :shell, "data-sidebar-surface") == ["solid"]
    assert attr(document, :shell, "data-aside-surface") == ["soft"]
    assert attr(document, :shell, "data-dividers") == [""]
    assert attr(document, :shell, "data-outline") == [""]
    assert attr(document, :shell, "data-inset") == []
    assert attr(document, :shell, "data-state") == []
    assert attr(document, :drawer, "data-state") == ["closed"]
    assert attr(document, :shell, "data-sidebar") == [""]
    assert attr(document, :shell, "data-aside") == [""]
    assert attr(document, :shell, "data-sidebar-position") == ["start"]
    assert attr(document, :shell, "data-collapse") == ["lg"]
  end

  test "maps every styled prop and forwards the base attributes", %{wrapper: wrapper} do
    document = render(wrapper, :props)

    assert attr(document, :shell, "data-layout") == ["app"]
    assert attr(document, :shell, "data-sidebar-position") == ["end"]
    assert attr(document, :shell, "data-sidebar-size") == ["sm"]
    assert attr(document, :shell, "data-aside-size") == ["lg"]
    assert attr(document, :shell, "data-gap") == ["none"]
    assert attr(document, :shell, "data-surface") == ["soft"]
    assert attr(document, :shell, "data-sidebar-surface") == ["transparent"]
    assert attr(document, :shell, "data-aside-surface") == ["strong"]
    assert attr(document, :shell, "data-dividers") == []
    assert attr(document, :shell, "data-outline") == []
    assert attr(document, :shell, "data-inset") == [""]
    assert attr(document, :shell, "data-collapse") == ["always"]
    assert attr(document, :drawer, "data-side") == ["end"]
    assert attr(document, :drawer, "data-collapse") == ["always"]
    assert attr(document, :shell, "id") == ["app-shell"]
    assert attr(document, :shell, "class") == ["custom"]
    assert attr(document, :shell, "data-testid") == ["shell"]

    assert LazyHTML.tag(part(document, "main")) == ["div"]
    assert part(document, "skip") |> LazyHTML.to_html() == ""
  end

  test "renders the region slots and merges their classes", %{wrapper: wrapper} do
    document = render(wrapper, :slot_classes)

    for {part, class} <- [
          {"banner", "banner-class"},
          {"header", "header-class"},
          {"sidebar", "sidebar-class"},
          {"aside", "aside-class"},
          {"footer", "footer-class"}
        ] do
      assert part_attr(document, part, "class") == [class]
    end
  end

  test "omits the drawer when there is no sidebar", %{wrapper: wrapper} do
    document = render(wrapper, :no_sidebar)

    assert attr(document, :shell, "data-sidebar") == []
    assert attr(document, :shell, "phx-hook") == []
    assert LazyHTML.query(document, ~s([data-element="drawer"])) |> LazyHTML.to_html() == ""
  end

  test "keeps the drawer when there is no aside", %{wrapper: wrapper} do
    document = render(wrapper, :no_aside)

    assert attr(document, :shell, "data-aside") == []
    assert attr(document, :drawer, "phx-hook") == ["FlintUI.Drawer"]
    assert count_part(document, "close") == 1
  end
end
