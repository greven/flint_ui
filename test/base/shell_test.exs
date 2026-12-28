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
        <:aside class="aside-class">Aside</:aside>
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
    assert TestDOM.attr(document, root, "data-sidebar-position") == "start"
    assert TestDOM.attr(document, root, "data-collapse") == "lg"
    assert TestDOM.attr(document, root, "data-footer-position") == "full"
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
      {&TestComponent.footer_column/1, drawer_attrs}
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
  end
end
