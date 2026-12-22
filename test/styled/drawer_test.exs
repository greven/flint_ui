defmodule FlintUI.Styled.DrawerTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:drawer, ~S'''
      def defaults(assigns) do
        ~H"""
        <.drawer id="filters">
          <:title>Filters</:title>
          <p>Body</p>
          <:footer><button type="button">Apply</button></:footer>
        </.drawer>
        """
      end

      def styled(assigns) do
        ~H"""
        <.drawer
          id="filters"
          side="bottom"
          size="lg"
          collapse="never"
          backdrop="blur"
          inset
          offset={12}
          modal={false}
          drag="snap"
        >
          <p>Body</p>
        </.drawer>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default styled props onto the drawer root", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :drawer, "data-drawer") == [""]
    assert attr(document, :drawer, "data-side") == ["end"]
    assert attr(document, :drawer, "data-size") == ["md"]
    assert attr(document, :drawer, "data-collapse") == ["always"]
    assert attr(document, :drawer, "data-backdrop") == ["dim"]
    assert attr(document, :drawer, "data-inset") == []
    assert attr(document, :drawer, "data-modal") == [""]
    assert attr(document, :drawer, "data-drag") == ["dismiss"]
  end

  test "maps styled prop overrides onto the drawer root", %{wrapper: wrapper} do
    document = render(wrapper, :styled)

    assert attr(document, :drawer, "data-side") == ["bottom"]
    assert attr(document, :drawer, "data-size") == ["lg"]
    assert attr(document, :drawer, "data-collapse") == ["never"]
    assert attr(document, :drawer, "data-backdrop") == ["blur"]
    assert attr(document, :drawer, "data-inset") == [""]
    assert attr(document, :drawer, "data-modal") == []
    assert attr(document, :drawer, "data-drag") == ["snap"]
  end

  test "writes a positive offset to the panel gutter style", %{wrapper: wrapper} do
    document = render(wrapper, :styled)

    assert attr(document, :drawer, "style") |> List.first() =~ "--fl-drawer-inset: 12px"
  end

  test "forwards slots to the headless regions", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert part(document, "title") |> LazyHTML.text() |> String.trim() == "Filters"
    assert part(document, "body") |> LazyHTML.text() |> String.trim() == "Body"
    assert part(document, "footer") |> LazyHTML.text() |> String.trim() == "Apply"
  end
end
