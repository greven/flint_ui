defmodule FlintUI.Base.DrawerTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.drawer id="filters">
        <:title>Filters</:title>
        <:description>Narrow the results.</:description>
        <p>Body</p>
        <:footer><button type="button">Apply</button></:footer>
      </.drawer>
      """
    end

    def opened(assigns) do
      ~H"""
      <.drawer id="filters" opened side="top" size="full" backdrop="blur">
        Body
      </.drawer>
      """
    end

    def in_flow(assigns) do
      ~H"""
      <.drawer id="filters" collapse="never">
        Body
      </.drawer>
      """
    end

    def non_modal(assigns) do
      ~H"""
      <.drawer id="filters" modal={false} backdrop="none" show_close={false}>
        Body
      </.drawer>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a native dialog root with the drawer identity and default hooks" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="drawer"])

    assert TestDOM.attr(document, root, "id") == "filters"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Drawer"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-state") == "closed"
    assert TestDOM.attr(document, root, "data-opened") == "false"
    assert TestDOM.attr(document, root, "data-side") == "end"
    assert TestDOM.attr(document, root, "data-size") == "md"
    assert TestDOM.attr(document, root, "data-collapse") == "always"
    assert TestDOM.attr(document, root, "data-backdrop") == "dim"
  end

  test "wires the title and description as the dialog name and description" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="drawer"])

    assert TestDOM.attr(document, ~s([data-part="title"]), "id") == "filters-title"
    assert TestDOM.attr(document, ~s([data-part="description"]), "id") == "filters-description"
    assert TestDOM.attr(document, root, "aria-labelledby") == "filters-title"
    assert TestDOM.attr(document, root, "aria-describedby") == "filters-description"
  end

  test "renders the body and footer regions" do
    document = render(&TestComponent.default/1)

    assert TestDOM.text(document, ~s([data-part="body"])) =~ "Body"
    assert TestDOM.text(document, ~s([data-part="footer"])) =~ "Apply"
  end

  test "maps configured props to data hooks when opened" do
    document = render(&TestComponent.opened/1)
    root = ~s([data-element="drawer"])

    assert TestDOM.attr(document, root, "data-state") == "open"
    assert TestDOM.attr(document, root, "data-opened") == "true"
    assert TestDOM.attr(document, root, "data-side") == "top"
    assert TestDOM.attr(document, root, "data-size") == "full"
    assert TestDOM.attr(document, root, "data-backdrop") == "blur"
  end

  test "uses role=none for an in-flow drawer" do
    document = render(&TestComponent.in_flow/1)
    root = ~s([data-element="drawer"])

    assert TestDOM.attr(document, root, "data-collapse") == "never"
    assert TestDOM.attr(document, root, "role") == "none"
    assert TestDOM.attr(document, root, "aria-modal") == nil
  end

  test "omits the close button and handle when disabled" do
    document = render(&TestComponent.non_modal/1)

    assert TestDOM.empty?(document, ~s([data-part="close"]))
    assert TestDOM.attr(document, ~s([data-element="drawer"]), "data-backdrop") == "none"
  end
end
