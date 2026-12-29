defmodule FlintUI.Base.ShellTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def full(assigns) do
      ~H"""
      <.shell id="app-shell" aside_label="On this page">
        <:banner class="banner-class">Banner</:banner>
        <:header class="header-class">Header</:header>
        <:sidebar_header class="sb-header-class">Sidebar header</:sidebar_header>
        <:sidebar class="sidebar-class">Sidebar</:sidebar>
        <:sidebar_footer class="sb-footer-class">Sidebar footer</:sidebar_footer>
        <:aside_header class="as-header-class">Aside header</:aside_header>
        <:aside class="aside-class">Aside</:aside>
        <:aside_footer class="as-footer-class">Aside footer</:aside_footer>
        <p>Main</p>
        <:footer class="footer-class">Footer</:footer>
      </.shell>
      """
    end

    def sidebar_end(assigns) do
      ~H"""
      <.shell id="app-shell" sidebar_position="end">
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

    def minimal(assigns) do
      ~H"""
      <.shell id="app-shell" skip={false}>
        Main
      </.shell>
      """
    end

    def open(assigns) do
      ~H"""
      <.shell id="app-shell" open>
        <:sidebar>Sidebar</:sidebar>
        Main
      </.shell>
      """
    end

    def sidebar_close(assigns) do
      ~H"""
      <.shell id="app-shell" show_close>
        <:sidebar>Sidebar</:sidebar>
        <:sidebar_close><span data-test="custom-close">x</span></:sidebar_close>
        Main
      </.shell>
      """
    end

    def push(assigns) do
      ~H"""
      <.shell id="app-shell" collapse_mode="push">
        <:sidebar>Sidebar</:sidebar>
        Main
      </.shell>
      """
    end

    def mini(assigns) do
      ~H"""
      <.shell id="app-shell" collapse_mode="mini">
        <:sidebar>Sidebar</:sidebar>
        Main
      </.shell>
      """
    end

    def footer_column(assigns) do
      ~H"""
      <.shell id="app-shell" footer_position="column">
        <:header>Header</:header>
        <:sidebar>Sidebar</:sidebar>
        <:aside>Aside</:aside>
        <p>Main</p>
        <:footer>Footer</:footer>
      </.shell>
      """
    end

    def resizable(assigns) do
      ~H"""
      <.shell id="app-shell" sidebar_resizable aside_resizable>
        <:sidebar>Sidebar</:sidebar>
        <:aside>Aside</:aside>
        Main
      </.shell>
      """
    end

    def resizable_always(assigns) do
      ~H"""
      <.shell id="app-shell" collapse="always" sidebar_resizable aside_resizable>
        <:sidebar>Sidebar</:sidebar>
        <:aside>Aside</:aside>
        Main
      </.shell>
      """
    end

    def resizable_end(assigns) do
      ~H"""
      <.shell id="app-shell" sidebar_position="end" sidebar_resizable aside_resizable>
        <:sidebar>Sidebar</:sidebar>
        <:aside>Aside</:aside>
        Main
      </.shell>
      """
    end

    def collapsed(assigns) do
      ~H"""
      <.shell id="app-shell" sidebar_collapsed>
        <:sidebar>Sidebar</:sidebar>
        Main
      </.shell>
      """
    end

    def callbacks(assigns) do
      ~H"""
      <.shell
        id="app-shell"
        sidebar_resizable
        on_sidebar_resize="sidebar_resized"
        on_aside_resize="aside_resized"
        on_sidebar_collapse="sidebar_collapsed"
      >
        <:sidebar>Sidebar</:sidebar>
        <:aside>Aside</:aside>
        Main
      </.shell>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  defp body_parts(document) do
    document
    |> TestDOM.query(~s([data-part="body"] > [data-part]))
    |> LazyHTML.attribute("data-part")
  end

  test "renders the scaffold with the shell hooks" do
    document = render(&TestComponent.full/1)
    root = ~s([data-element="shell"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "id") == "app-shell"
    assert TestDOM.attr(document, root, "data-sidebar") == ""
    assert TestDOM.attr(document, root, "data-sidebar-header") == ""
    assert TestDOM.attr(document, root, "data-sidebar-footer") == ""
    assert TestDOM.attr(document, root, "data-aside") == ""
    assert TestDOM.attr(document, root, "data-aside-header") == ""
    assert TestDOM.attr(document, root, "data-aside-footer") == ""
    assert TestDOM.attr(document, root, "data-sidebar-position") == "start"
    assert TestDOM.attr(document, root, "data-collapse") == "lg"
    assert TestDOM.attr(document, root, "data-collapse-mode") == "overlay"
    assert TestDOM.attr(document, root, "data-footer-position") == "full"
  end

  test "collapse_mode push renders the hook and a non-modal sidebar drawer" do
    root = ~s([data-element="shell"])
    sidebar = ~s([data-element="drawer"][data-part="sidebar"])

    overlay = render(&TestComponent.full/1)
    assert TestDOM.attr(overlay, sidebar, "data-modal") == ""

    push = render(&TestComponent.push/1)
    assert TestDOM.attr(push, root, "data-collapse-mode") == "push"
    assert TestDOM.attr(push, sidebar, "data-modal") == nil
    assert TestDOM.attr(push, sidebar, "data-collapse") == "lg"

    mini = render(&TestComponent.mini/1)
    assert TestDOM.attr(mini, root, "data-collapse-mode") == "mini"
    assert TestDOM.attr(mini, sidebar, "data-modal") == nil
    assert TestDOM.attr(mini, sidebar, "data-collapse") == "lg"
  end

  test "renders the skip link targeting main and all regions" do
    document = render(&TestComponent.full/1)

    assert TestDOM.attr(document, ~s([data-part="skip"]), "href") == "#app-shell-main"
    assert TestDOM.attr(document, ~s([data-part="main"]), "id") == "app-shell-main"
    assert TestDOM.attr(document, ~s([data-part="main"]), "tabindex") == "-1"

    assert TestDOM.text(document, ~s([data-element="shell"] > [data-part="banner"])) == "Banner"
    assert TestDOM.text(document, ~s([data-part="column"] > [data-part="header"])) == "Header"
    assert TestDOM.text(document, ~s([data-element="shell"] > [data-part="footer"])) == "Footer"

    aside = ~s([data-part="aside"])
    assert LazyHTML.tag(TestDOM.part(document, "aside")) == ["aside"]
    assert TestDOM.attr(document, aside, "aria-label") == "On this page"
  end

  test "renders the sidebar as a drawer with header and footer" do
    document = render(&TestComponent.full/1)
    sidebar = ~s([data-part="sidebar"])

    assert TestDOM.attr(document, sidebar, "id") == "app-shell-sidebar"
    assert TestDOM.attr(document, sidebar, "data-element") == "drawer"

    assert TestDOM.count(document, ~s([data-part="sidebar"] [data-part="header"])) == 1
    assert TestDOM.count(document, ~s([data-part="sidebar"] [data-part="footer"])) == 1
  end

  test "renders the aside with pinned header and footer around a scrolling body" do
    document = render(&TestComponent.full/1)
    aside = ~s([data-part="aside"])

    parts =
      document
      |> TestDOM.query(~s(#{aside} > [data-part]))
      |> LazyHTML.attribute("data-part")

    assert parts == ["aside-header", "aside-body", "aside-footer"]
    assert TestDOM.text(document, ~s(#{aside} > [data-part="aside-header"])) == "Aside header"
    assert TestDOM.text(document, ~s(#{aside} > [data-part="aside-body"])) == "Aside"
    assert TestDOM.text(document, ~s(#{aside} > [data-part="aside-footer"])) == "Aside footer"

    # Without the slots only the scrolling body renders.
    plain = render(&TestComponent.no_sidebar/1)
    root = ~s([data-element="shell"])

    assert TestDOM.count(plain, ~s(#{aside} > [data-part="aside-body"])) == 1
    assert TestDOM.empty?(plain, ~s([data-part="aside-header"]))
    assert TestDOM.empty?(plain, ~s([data-part="aside-footer"]))
    assert TestDOM.attr(plain, root, "data-aside-header") == nil
    assert TestDOM.attr(plain, root, "data-aside-footer") == nil
  end

  test "renders sidebar_close content only when show_close is set" do
    close = ~s([data-part="sidebar"] [data-element="close_button"])

    # Default: no close button — the header toggle, backdrop, and Escape close the drawer.
    default = render(&TestComponent.full/1)
    assert TestDOM.empty?(default, close)

    document = render(&TestComponent.sidebar_close/1)
    assert TestDOM.count(document, ~s(#{close} [data-test="custom-close"])) == 1
    assert TestDOM.empty?(document, ~s(#{close} [data-part="close-icon"]))
  end

  test "keeps DOM order in step with the sidebar position" do
    assert render(&TestComponent.full/1) |> body_parts() == ["sidebar", "column", "aside"]
    assert render(&TestComponent.sidebar_end/1) |> body_parts() == ["aside", "column", "sidebar"]
  end

  test "renders the header and main inside the content column" do
    document = render(&TestComponent.full/1)

    column_parts =
      document
      |> TestDOM.query(~s([data-part="column"] > [data-part]))
      |> LazyHTML.attribute("data-part")

    assert column_parts == ["header", "main"]
  end

  test "footer_position column renders the footer inside the column after main" do
    document = render(&TestComponent.footer_column/1)

    assert TestDOM.attr(document, ~s([data-element="shell"]), "data-footer-position") == "column"
    assert TestDOM.text(document, ~s([data-part="column"] > [data-part="footer"])) == "Footer"
    assert TestDOM.count(document, ~s([data-element="shell"] > [data-part="footer"])) == 0

    column_parts =
      document
      |> TestDOM.query(~s([data-part="column"] > [data-part]))
      |> LazyHTML.attribute("data-part")

    assert column_parts == ["header", "main", "footer"]
  end

  test "omits the drawer when there is no sidebar" do
    document = render(&TestComponent.no_sidebar/1)
    root = ~s([data-element="shell"])

    assert TestDOM.attr(document, root, "data-sidebar") == nil
    assert TestDOM.attr(document, root, "data-aside") == ""
    assert TestDOM.empty?(document, ~s([data-element="drawer"]))
    assert body_parts(document) == ["column", "aside"]
  end

  test "omits the skip link when skip is false" do
    document = render(&TestComponent.minimal/1)

    assert TestDOM.empty?(document, ~s([data-part="skip"]))
    assert TestDOM.count(document, ~s([data-part="main"])) == 1
  end

  test "renders resize handles as focusable separators beside their rails" do
    document = render(&TestComponent.resizable/1)

    sidebar_handle = ~s([data-part="sidebar-resize-handle"])
    assert TestDOM.attr(document, sidebar_handle, "role") == "separator"
    assert TestDOM.attr(document, sidebar_handle, "aria-orientation") == "vertical"
    assert TestDOM.attr(document, sidebar_handle, "aria-label") == "Resize sidebar"
    assert TestDOM.attr(document, sidebar_handle, "tabindex") == "0"

    aside_handle = ~s([data-part="aside-resize-handle"])
    assert TestDOM.attr(document, aside_handle, "role") == "separator"
    assert TestDOM.attr(document, aside_handle, "aria-label") == "Resize aside"

    assert body_parts(document) == [
             "sidebar",
             "sidebar-resize-handle",
             "column",
             "aside",
             "aside-resize-handle"
           ]

    assert render(&TestComponent.resizable_end/1) |> body_parts() == [
             "aside",
             "aside-resize-handle",
             "column",
             "sidebar",
             "sidebar-resize-handle"
           ]
  end

  test "omits resize handles when collapse is always" do
    document = render(&TestComponent.resizable_always/1)

    assert TestDOM.empty?(document, ~s([data-part="sidebar-resize-handle"]))
    assert TestDOM.empty?(document, ~s([data-part="aside-resize-handle"]))
  end

  test "omits resize handles when the rails are not resizable" do
    document = render(&TestComponent.full/1)

    assert TestDOM.empty?(document, ~s([data-part="sidebar-resize-handle"]))
    assert TestDOM.empty?(document, ~s([data-part="aside-resize-handle"]))
  end

  test "renders the collapsed hook and the server callback attrs" do
    document = render(&TestComponent.collapsed/1)
    assert TestDOM.attr(document, ~s([data-element="shell"]), "data-sidebar-collapsed") == ""

    document = render(&TestComponent.callbacks/1)
    root = ~s([data-element="shell"])
    assert TestDOM.attr(document, root, "data-on-sidebar-resize") == "sidebar_resized"
    assert TestDOM.attr(document, root, "data-on-aside-resize") == "aside_resized"
    assert TestDOM.attr(document, root, "data-on-sidebar-collapse") == "sidebar_collapsed"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Shell"
  end

  test "every rendered part attribute is declared in the schema" do
    # The sidebar part is the nested drawer's root element, and the drawer's
    # header/footer/body parts sit inside it; their attributes are declared in
    # FlintUI.Base.Drawer's schema, not the shell's.
    drawer_attrs =
      ~w(phx-hook data-state data-opened data-side data-size data-collapse data-backdrop
         data-modal data-drag data-snap-points data-close-threshold data-close-on-esc
         data-close-on-backdrop data-lock-scroll role aria-label)

    scenarios = [
      {&TestComponent.full/1, drawer_attrs ++ ["class"]},
      {&TestComponent.sidebar_end/1, drawer_attrs},
      {&TestComponent.no_sidebar/1, []},
      {&TestComponent.minimal/1, []},
      {&TestComponent.open/1, drawer_attrs},
      {&TestComponent.sidebar_close/1, drawer_attrs},
      {&TestComponent.footer_column/1, drawer_attrs},
      {&TestComponent.resizable/1, drawer_attrs},
      {&TestComponent.resizable_end/1, drawer_attrs},
      {&TestComponent.resizable_always/1, drawer_attrs},
      {&TestComponent.collapsed/1, drawer_attrs},
      {&TestComponent.push/1, drawer_attrs},
      {&TestComponent.mini/1, drawer_attrs},
      {&TestComponent.callbacks/1, drawer_attrs}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Shell, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    shell = FlintUI.Base.Shell

    full = render(&TestComponent.full/1)
    PartsContract.assert_state(shell, full, "closed")
    PartsContract.assert_state(shell, full, "open", false)

    open = render(&TestComponent.open/1)
    PartsContract.assert_state(shell, open, "open")
    PartsContract.assert_state(shell, open, "closed", false)

    no_sidebar = render(&TestComponent.no_sidebar/1)
    PartsContract.assert_state(shell, no_sidebar, "open", false)
    PartsContract.assert_state(shell, no_sidebar, "closed", false)

    PartsContract.assert_state(shell, full, "collapsed", false)

    collapsed = render(&TestComponent.collapsed/1)
    PartsContract.assert_state(shell, collapsed, "collapsed")

    PartsContract.assert_state(shell, full, "push", false)

    push = render(&TestComponent.push/1)
    PartsContract.assert_state(shell, push, "push")

    PartsContract.assert_state(shell, full, "mini", false)

    mini = render(&TestComponent.mini/1)
    PartsContract.assert_state(shell, mini, "mini")
  end
end
