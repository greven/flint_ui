defmodule FlintUI.Styled.DrawerTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:drawer, ~S'''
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

      def configured(assigns) do
        ~H"""
        <.drawer
          id="filters"
          opened
          side="bottom"
          size="lg"
          collapse="never"
          backdrop="blur"
          inset
          offset={12}
          modal={false}
          drag="snap"
          class="custom"
          data-testid="drawer"
        >
          Body
        </.drawer>
        """
      end

      def slot_classes(assigns) do
        ~H"""
        <.drawer id="filters">
          <:header class="header-class">Header</:header>
          <:footer class="footer-class">Footer</:footer>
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

      def hidden_handle(assigns) do
        ~H"""
        <.drawer id="filters" side="bottom" drag="snap" show_handle={false}>
          Body
        </.drawer>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default drawer hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(LazyHTML.query(document, ~s([data-element="drawer"]))) == ["dialog"]
    assert attr(document, :drawer, "data-drawer") == [""]
    assert attr(document, :drawer, "data-side") == ["end"]
    assert attr(document, :drawer, "data-size") == ["md"]
    assert attr(document, :drawer, "data-collapse") == ["always"]
    assert attr(document, :drawer, "data-backdrop") == ["dim"]
    assert attr(document, :drawer, "data-inset") == []
    assert attr(document, :drawer, "data-offset") == []
    assert attr(document, :drawer, "data-modal") == [""]
    assert attr(document, :drawer, "data-drag") == ["dismiss"]
    assert attr(document, :drawer, "data-state") == ["closed"]
  end

  test "maps every configured prop and forwards the base attributes", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    assert attr(document, :drawer, "data-side") == ["bottom"]
    assert attr(document, :drawer, "data-size") == ["lg"]
    assert attr(document, :drawer, "data-collapse") == ["never"]
    assert attr(document, :drawer, "data-backdrop") == ["blur"]
    assert attr(document, :drawer, "data-inset") == [""]
    assert attr(document, :drawer, "data-offset") == ["12"]
    assert attr(document, :drawer, "style") |> List.first() =~ "--fl-drawer-inset: 12px"
    assert attr(document, :drawer, "role") == ["none"]
    assert attr(document, :drawer, "data-modal") == []
    assert attr(document, :drawer, "data-drag") == ["snap"]
    assert attr(document, :drawer, "data-opened") == ["true"]
    assert attr(document, :drawer, "id") == ["filters"]
    assert attr(document, :drawer, "class") == ["custom"]
    assert attr(document, :drawer, "data-testid") == ["drawer"]
  end

  test "renders the grab handle for a vertical drawer that accepts drags", %{wrapper: wrapper} do
    # The handle is base behavior driven by `side` and `drag`, so the wrapper
    # must forward both as real component attrs, not only as `data-*` hooks.
    assert LazyHTML.to_html(part(render(wrapper, :configured), "handle")) != ""
    assert LazyHTML.to_html(part(render(wrapper, :defaults), "handle")) == ""
  end

  test "merges header and footer slot classes", %{wrapper: wrapper} do
    document = render(wrapper, :slot_classes)

    assert part_attr(document, "header", "class") == ["header-class"]
    assert part_attr(document, "footer", "class") == ["footer-class"]
  end

  test "forwards show_handle to the base drawer", %{wrapper: wrapper} do
    document = render(wrapper, :hidden_handle)

    assert attr(document, :drawer, "data-drag") == ["snap"]
    assert attr(document, :drawer, "data-side") == ["bottom"]
    assert part(document, "handle") |> LazyHTML.to_html() == ""
  end

  test "forwards the slots onto the base regions", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert part_attr(document, "title", "id") == ["filters-title"]
    assert attr(document, :drawer, "aria-labelledby") == ["filters-title"]
    assert part_attr(document, "panel", "aria-labelledby") == []
    assert part(document, "body") |> LazyHTML.text() |> String.trim() == "Body"
    assert part(document, "footer") |> LazyHTML.text() |> String.trim() == "Apply"

    close = part(document, "close")
    assert LazyHTML.query(close, ~s([data-element="icon"].lucide-x)) != []
  end

  test "supplies the fallback close icon unless the caller overrides the slot", %{
    wrapper: wrapper
  } do
    document = render(wrapper, :custom_close)

    assert LazyHTML.query(part(document, "close"), "#custom-close") != []

    assert LazyHTML.query(part(document, "close"), ~s([data-element="icon"]))
           |> LazyHTML.to_html() == ""
  end
end
