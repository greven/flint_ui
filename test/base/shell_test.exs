defmodule FlintUI.Base.ShellTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def full(assigns) do
      ~H"""
      <.shell id="app-shell" aside_label="On this page">
        <:banner class="banner-class">
          <p>Banner</p>
        </:banner>
        <:header class="header-class">
          <p>Header</p>
        </:header>
        <:sidebar_header class="sidebar-header-class">
          <p>Sidebar header</p>
        </:sidebar_header>
        <:sidebar class="sidebar-class">
          <p>Sidebar</p>
        </:sidebar>
        <:sidebar_footer class="sidebar-footer-class">
          <p>Sidebar footer</p>
        </:sidebar_footer>
        <:aside class="aside-class">
          <p>Aside</p>
        </:aside>
        <p>Main</p>
        <:footer class="footer-class">
          <p>Footer</p>
        </:footer>
      </.shell>
      """
    end

    def sidebar_end(assigns) do
      ~H"""
      <.shell id="app-shell" sidebar_position="end">
        <:sidebar_header>End header</:sidebar_header>
        <:sidebar>Sidebar</:sidebar>
        <:sidebar_footer>End footer</:sidebar_footer>
        <:aside>Aside</:aside>
        Main
      </.shell>
      """
    end

    def no_sidebar(assigns) do
      ~H"""
      <.shell id="app-shell" sidebar_position="end">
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

    def overrides(assigns) do
      ~H"""
      <.shell
        id="app-shell"
        main_as="div"
        footer_as="div"
        aside_as="div"
        aside_label=""
        skip={false}
        open
        collapse="never"
      >
        <:sidebar>Sidebar</:sidebar>
        <:aside>Aside</:aside>
        Main
        <:footer>Footer</:footer>
      </.shell>
      """
    end
  end

  defp render(fun, assigns \\ %{}) do
    render_component(fun, assigns) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="shell"]))
  defp attr(document, name), do: document |> root() |> LazyHTML.attribute(name)
  defp part(document, name), do: LazyHTML.query(document, ~s([data-part="#{name}"]))

  defp region_part(document, name),
    do: LazyHTML.query(document, ~s([data-element="shell"] > [data-part="#{name}"]))

  defp body_parts(document) do
    document
    |> LazyHTML.query(~s([data-part="body"] > [data-part]))
    |> LazyHTML.attribute("data-part")
  end

  test "renders the scaffold with the shell hooks" do
    document = render(&TestComponent.full/1)

    assert LazyHTML.tag(root(document)) == ["div"]
    assert attr(document, "data-element") == ["shell"]
    assert attr(document, "data-part") == ["root"]
    assert attr(document, "data-state") == []
    assert attr(document, "data-sidebar") == [""]
    assert attr(document, "data-sidebar-header") == [""]
    assert attr(document, "data-sidebar-footer") == [""]
    assert attr(document, "data-aside") == [""]
    assert attr(document, "data-sidebar-position") == ["start"]
    assert attr(document, "data-collapse") == ["lg"]
    assert attr(document, "phx-hook") == []
    assert attr(document, "id") == ["app-shell"]
  end

  test "renders every region and links the skip target to main" do
    document = render(&TestComponent.full/1)

    skip = part(document, "skip")
    main = part(document, "main")
    sidebar = part(document, "sidebar")
    aside = part(document, "aside")

    assert LazyHTML.attribute(skip, "href") == ["#app-shell-main"]
    assert LazyHTML.attribute(main, "id") == ["app-shell-main"]
    assert LazyHTML.attribute(main, "tabindex") == ["-1"]
    assert LazyHTML.attribute(sidebar, "id") == ["app-shell-sidebar"]
    assert LazyHTML.attribute(sidebar, "data-element") == ["drawer"]
    assert LazyHTML.attribute(sidebar, "data-state") == ["closed"]
    assert LazyHTML.attribute(sidebar, "data-side") == ["start"]
    assert LazyHTML.attribute(sidebar, "data-collapse") == ["lg"]
    assert LazyHTML.attribute(sidebar, "role") == ["none"]

    panel = part(document, "panel")
    assert LazyHTML.attribute(panel, "id") == ["app-shell-sidebar-panel"]
    assert LazyHTML.attribute(panel, "tabindex") == ["-1"]
    assert part(document, "close") != []

    assert LazyHTML.tag(aside) == ["aside"]
    assert LazyHTML.attribute(aside, "aria-label") == ["On this page"]

    sidebar_header = LazyHTML.query(sidebar, ~s([data-part="header"]))
    sidebar_footer = LazyHTML.query(sidebar, ~s([data-part="footer"]))

    assert LazyHTML.text(sidebar_header) |> String.trim() == "Sidebar header"
    assert LazyHTML.text(sidebar_footer) |> String.trim() == "Sidebar footer"

    assert region_part(document, "banner") |> LazyHTML.text() |> String.trim() == "Banner"
    assert region_part(document, "header") |> LazyHTML.text() |> String.trim() == "Header"
    assert region_part(document, "footer") |> LazyHTML.text() |> String.trim() == "Footer"
  end

  test "merges region slot classes onto their wrappers" do
    document = render(&TestComponent.full/1)

    for {part, class} <- [
          {"banner", "banner-class"},
          {"header", "header-class"},
          {"sidebar", "sidebar-class"},
          {"aside", "aside-class"},
          {"footer", "footer-class"}
        ] do
      node =
        if part in ["banner", "header", "footer"],
          do: region_part(document, part),
          else: part(document, part)

      assert node |> LazyHTML.attribute("class") == [class]
    end

    sidebar = part(document, "sidebar")
    sidebar_header = LazyHTML.query(sidebar, ~s([data-part="header"]))
    sidebar_footer = LazyHTML.query(sidebar, ~s([data-part="footer"]))

    assert LazyHTML.attribute(sidebar_header, "class") == ["sidebar-header-class"]
    assert LazyHTML.attribute(sidebar_footer, "class") == ["sidebar-footer-class"]
  end

  test "keeps DOM order in step with the sidebar position" do
    assert render(&TestComponent.full/1) |> body_parts() == ["sidebar", "main", "aside"]

    assert render(&TestComponent.sidebar_end/1) |> body_parts() == ["aside", "main", "sidebar"]
  end

  test "renders sidebar chrome on an end-positioned sidebar" do
    document = render(&TestComponent.sidebar_end/1)
    sidebar = part(document, "sidebar")

    assert LazyHTML.query(sidebar, ~s([data-part="header"])) |> LazyHTML.text() |> String.trim() ==
             "End header"

    assert LazyHTML.query(sidebar, ~s([data-part="footer"])) |> LazyHTML.text() |> String.trim() ==
             "End footer"
  end

  test "omits the drawer when there is no sidebar" do
    document = render(&TestComponent.no_sidebar/1)

    assert attr(document, "data-sidebar") == []
    assert attr(document, "data-aside") == [""]
    assert attr(document, "phx-hook") == []
    assert LazyHTML.query(document, ~s([data-element="drawer"])) |> LazyHTML.to_html() == ""
    assert body_parts(document) == ["main", "aside"]
  end

  test "keeps main when there is no aside" do
    document = render(&TestComponent.no_aside/1)

    assert attr(document, "data-aside") == []
    assert body_parts(document) == ["sidebar", "main"]
  end

  test "forwards the escape hatches and drawer state" do
    document = render(&TestComponent.overrides/1)

    assert LazyHTML.tag(part(document, "main")) == ["div"]
    assert LazyHTML.tag(part(document, "footer")) == ["div"]
    assert LazyHTML.tag(part(document, "aside")) == ["div"]
    assert LazyHTML.attribute(part(document, "aside"), "aria-label") == []
    assert part(document, "skip") |> LazyHTML.to_html() == ""
    assert attr(document, "data-state") == []
    assert attr(document, "phx-hook") == []
    assert part(document, "sidebar") |> LazyHTML.attribute("data-state") == ["open"]
  end
end
