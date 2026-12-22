defmodule FlintUI.Base.HeaderTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.header id="site-header">
        <:brand><a href="/">Acme</a></:brand>
        <:nav><a href="/docs">Docs</a></:nav>
        <:actions><button type="button">Sign in</button></:actions>
      </.header>
      """
    end

    def with_mobile(assigns) do
      ~H"""
      <.header id="site-header" open toggle_label="Open menu">
        <:brand>Acme</:brand>
        <:nav><a href="/docs">Docs</a></:nav>
        <:mobile><a href="/mobile">Mobile</a></:mobile>
      </.header>
      """
    end

    def toggle_start(assigns) do
      ~H"""
      <.header id="site-header" toggle_position="start">
        <:brand>Acme</:brand>
        <:nav><a href="/docs">Docs</a></:nav>
      </.header>
      """
    end

    def bare(assigns) do
      ~H"""
      <.header id="site-header">
        <:brand>Acme</:brand>
      </.header>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the root with the header identity and hook" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="header"])

    assert TestDOM.attr(document, root, "id") == "site-header"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Header"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-state") == "closed"
  end

  test "renders the brand, nav, and actions regions" do
    document = render(&TestComponent.default/1)

    assert TestDOM.text(document, ~s([data-part="brand"])) =~ "Acme"
    assert TestDOM.text(document, ~s([data-part="nav"])) =~ "Docs"
    assert TestDOM.text(document, ~s([data-part="actions"])) =~ "Sign in"
  end

  test "renders the mobile toggle with ARIA wiring" do
    document = render(&TestComponent.default/1)
    toggle = ~s([data-part="toggle"])

    assert TestDOM.attr(document, toggle, "type") == "button"
    assert TestDOM.attr(document, toggle, "aria-controls") == "site-header-nav"
    assert TestDOM.attr(document, toggle, "aria-expanded") == "false"
    assert TestDOM.attr(document, toggle, "aria-label") == "Menu"
  end

  test "uses the mobile slot as the panel and reflects the open state" do
    document = render(&TestComponent.with_mobile/1)
    root = ~s([data-element="header"])
    toggle = ~s([data-part="toggle"])

    assert TestDOM.attr(document, root, "data-state") == "open"
    assert TestDOM.attr(document, root, "data-mobile") == ""
    assert TestDOM.attr(document, toggle, "aria-controls") == "site-header-mobile"
    assert TestDOM.attr(document, toggle, "aria-expanded") == "true"
    assert TestDOM.attr(document, toggle, "aria-label") == "Open menu"
    assert TestDOM.text(document, ~s([data-part="mobile"])) =~ "Mobile"
  end

  test "places the toggle before the brand when toggle_position is start" do
    document = render(&TestComponent.toggle_start/1)

    parts =
      document
      |> TestDOM.query(~s([data-part="bar"] > [data-part]))
      |> Enum.flat_map(&LazyHTML.attribute(&1, "data-part"))

    assert List.first(parts) == "toggle"
  end

  test "omits the toggle and hook when there is no nav or mobile panel" do
    document = render(&TestComponent.bare/1)

    assert TestDOM.empty?(document, ~s([data-part="toggle"]))
    assert TestDOM.attr(document, ~s([data-element="header"]), "phx-hook") == nil
  end
end
