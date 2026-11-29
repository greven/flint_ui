defmodule FlintUI.Base.DrawerTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def defaults(assigns) do
      ~H"""
      <.drawer id="filters">
        <:header>Header</:header>
        <:title>Filters</:title>
        <:description>Narrow the results.</:description>
        <p>Body</p>
        <:footer><button type="button">Apply</button></:footer>
      </.drawer>
      """
    end

    def opened(assigns) do
      ~H"""
      <.drawer
        id="filters"
        opened
        side="top"
        size="full"
        collapse="md"
        backdrop="blur"
        inset
        offset={12}
        drag="snap"
        snap_points={[0.2, 0.6]}
        close_threshold={0.4}
        close_on_esc={false}
        close_on_backdrop={false}
        lock_scroll={false}
        open_event="drawer_opened"
        close_event="drawer_closed"
        toggle_event="drawer_toggled"
        aria_label="Filters"
        class="custom"
        data-testid="drawer"
      >
        Body
      </.drawer>
      """
    end

    def non_modal(assigns) do
      ~H"""
      <.drawer id="filters" modal={false} backdrop="none" drag="none" show_close={false}>
        Body
      </.drawer>
      """
    end

    def hidden_handle(assigns) do
      ~H"""
      <.drawer id="filters" side="bottom" drag="snap" show_handle={false}>
        Body
      </.drawer>
      """
    end

    def custom_close(assigns) do
      ~H"""
      <.drawer id="filters">
        <:close><span id="custom-close">x</span></:close>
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

    def opened_overlay(assigns) do
      ~H"""
      <.drawer id="filters" opened aria_label="Filters">
        Body
      </.drawer>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="drawer"]))
  defp part(document, name), do: LazyHTML.query(document, ~s([data-part="#{name}"]))
  defp attr(document, name), do: document |> root() |> LazyHTML.attribute(name)

  defp part_attr(document, name, attribute) do
    document |> part(name) |> LazyHTML.attribute(attribute)
  end

  test "declares its element type, parts, states, events, and keyboard" do
    assert %FlintUI.Meta{name: :drawer, type: :overlay, status: :draft} =
             FlintUI.Base.Drawer.meta()

    assert Enum.map(FlintUI.Base.Drawer.parts_attrs(), &elem(&1, 0)) == [
             :root,
             :backdrop,
             :panel,
             :handle,
             :header,
             :title,
             :description,
             :close,
             :close_icon,
             :body,
             :footer
           ]

    assert Enum.any?(FlintUI.Base.Drawer.states(), &(&1.name == "open"))
    assert Enum.any?(FlintUI.Base.Drawer.events(), &(&1.name == "fl:drawer:open"))
    assert Enum.any?(FlintUI.Base.Drawer.events(), &(&1.name == "fl:drawer:snap"))
    assert Enum.any?(FlintUI.Base.Drawer.keyboard(), &(&1.keys == "Escape"))
  end

  test "renders the default root and panel hooks" do
    document = render(&TestComponent.defaults/1)

    assert LazyHTML.tag(root(document)) == ["dialog"]
    assert attr(document, "id") == ["filters"]
    assert attr(document, "phx-hook") == ["FlintUI.Drawer"]
    assert attr(document, "data-part") == ["root"]
    assert attr(document, "data-state") == ["closed"]
    assert attr(document, "data-opened") == ["false"]
    assert attr(document, "data-side") == ["end"]
    assert attr(document, "data-size") == ["md"]
    assert attr(document, "data-collapse") == ["always"]
    assert attr(document, "data-backdrop") == ["dim"]
    assert attr(document, "data-offset") == []
    assert attr(document, "data-drag") == ["dismiss"]
    assert attr(document, "data-close-on-esc") == [""]
    assert attr(document, "data-close-on-backdrop") == [""]
    assert attr(document, "data-lock-scroll") == [""]
    assert attr(document, "role") == []
    assert attr(document, "aria-modal") == []

    assert part_attr(document, "panel", "id") == ["filters-panel"]
    assert part_attr(document, "panel", "tabindex") == ["-1"]
    assert part_attr(document, "panel", "role") == []
    assert part_attr(document, "panel", "aria-modal") == []
    assert part_attr(document, "panel", "aria-labelledby") == []
  end

  test "renders the regions and wires the title and description" do
    document = render(&TestComponent.defaults/1)

    assert part_attr(document, "title", "id") == ["filters-title"]
    assert part_attr(document, "description", "id") == ["filters-description"]
    assert attr(document, "aria-labelledby") == ["filters-title"]
    assert attr(document, "aria-describedby") == ["filters-description"]
    assert part_attr(document, "panel", "aria-labelledby") == []
    assert part_attr(document, "panel", "aria-describedby") == []

    header = part(document, "header") |> LazyHTML.text()

    assert header =~ "Header"
    assert header =~ "Filters"
    assert header =~ "Narrow the results."
    assert part(document, "body") |> LazyHTML.text() |> String.trim() == "Body"
    assert part(document, "footer") |> LazyHTML.text() |> String.trim() == "Apply"

    assert part_attr(document, "close", "aria-label") == ["Close"]
    assert part_attr(document, "close", "type") == ["button"]
  end

  test "opens the panel as a dialog and maps every configured prop" do
    document = render(&TestComponent.opened/1)

    assert attr(document, "data-state") == ["open"]
    assert attr(document, "data-opened") == ["true"]
    assert attr(document, "data-side") == ["top"]
    assert attr(document, "data-size") == ["full"]
    assert attr(document, "data-collapse") == ["md"]
    assert attr(document, "data-backdrop") == ["blur"]
    assert attr(document, "data-inset") == [""]
    assert attr(document, "data-offset") == ["12"]
    assert attr(document, "data-drag") == ["snap"]
    assert attr(document, "data-snap-points") == ["[0.2,0.6]"]
    assert attr(document, "data-close-threshold") == ["0.4"]
    assert attr(document, "data-close-on-esc") == []
    assert attr(document, "data-close-on-backdrop") == []
    assert attr(document, "data-lock-scroll") == []
    assert attr(document, "data-open-event") == ["drawer_opened"]
    assert attr(document, "data-close-event") == ["drawer_closed"]
    assert attr(document, "data-toggle-event") == ["drawer_toggled"]
    assert attr(document, "aria-label") == ["Filters"]
    assert attr(document, "role") == ["none"]
    assert attr(document, "aria-modal") == []
    assert attr(document, "class") == ["custom"]
    assert attr(document, "data-testid") == ["drawer"]

    assert part_attr(document, "panel", "role") == []
    assert part_attr(document, "panel", "aria-modal") == []
    assert part_attr(document, "panel", "aria-label") == []
    assert part_attr(document, "handle", "aria-hidden") == ["true"]
  end

  test "uses role none and no modal semantics in flow" do
    document = render(&TestComponent.in_flow/1)

    assert LazyHTML.tag(root(document)) == ["dialog"]
    assert attr(document, "data-collapse") == ["never"]
    assert attr(document, "role") == ["none"]
    assert attr(document, "aria-modal") == []
  end

  test "uses role none for a breakpoint drawer before the hook picks a mode" do
    document = render(&TestComponent.opened/1)

    assert attr(document, "data-collapse") == ["md"]
    assert attr(document, "role") == ["none"]
    assert attr(document, "aria-modal") == []
  end

  test "renders an open overlay-only drawer as a dialog" do
    document = render(&TestComponent.opened_overlay/1)

    assert attr(document, "role") == []
    assert attr(document, "aria-modal") == ["true"]
  end

  test "can hide the grab handle" do
    document = render(&TestComponent.hidden_handle/1)

    assert attr(document, "data-side") == ["bottom"]
    assert attr(document, "data-drag") == ["snap"]
    assert part(document, "handle") |> LazyHTML.to_html() == ""
    assert part(document, "header") |> LazyHTML.to_html() == ""
  end

  test "leaves the panel non-modal when requested" do
    document = render(&TestComponent.non_modal/1)

    assert attr(document, "data-modal") == []
    assert attr(document, "data-backdrop") == ["none"]
    assert attr(document, "data-drag") == ["none"]
    assert part(document, "close") |> LazyHTML.to_html() == ""
    assert part(document, "handle") |> LazyHTML.to_html() == ""
    assert part_attr(document, "panel", "role") == []
  end

  test "renders a custom close slot instead of the fallback glyph" do
    document = render(&TestComponent.custom_close/1)

    assert LazyHTML.query(part(document, "close"), "#custom-close") != []
    assert part(document, "close-icon") |> LazyHTML.to_html() == ""
  end

  test "the JS helpers return commands" do
    assert %Phoenix.LiveView.JS{} = FlintUI.Base.Drawer.open_drawer("filters")
    assert %Phoenix.LiveView.JS{} = FlintUI.Base.Drawer.close_drawer("filters")
    assert %Phoenix.LiveView.JS{} = FlintUI.Base.Drawer.toggle_drawer("filters")
  end
end
