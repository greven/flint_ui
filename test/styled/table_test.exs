defmodule FlintUI.Styled.TableTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:table, ~S'''
      def defaults(assigns) do
        ~H"""
        <.table rows={[%{id: 1, name: "Ada"}, %{id: 2, name: "Grace"}]} row_id={&"row-#{&1.id}"}>
          <:col :let={row} label="Name">{row.name}</:col>
        </.table>
        """
      end

      def customized(assigns) do
        ~H"""
        <.table
          rows={[%{id: 1, name: "Ada"}]}
          row_id={&"row-#{&1.id}"}
          size="lg"
          variant="outlined"
          striped
          hover={false}
          stack
        >
          <:col :let={row} label="Name">{row.name}</:col>
        </.table>
        """
      end

      def surface(assigns) do
        ~H"""
        <.table rows={[%{id: 1, name: "Ada"}]} variant="surface">
          <:col :let={row} label="Name">{row.name}</:col>
        </.table>
        """
      end

      def empty_rows(assigns) do
        ~H"""
        <.table rows={[]}>
          <:col :let={row} label="Name">{row.name}</:col>
          <:empty>No orders yet.</:empty>
        </.table>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default hooks on the root", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :table, "data-table") == [""]
    assert attr(document, :table, "data-size") == ["md"]
    assert attr(document, :table, "data-variant") == ["simple"]
    assert attr(document, :table, "data-hover") == [""]
    assert attr(document, :table, "data-striped") == []
    assert attr(document, :table, "data-stack") == []
  end

  test "maps size, variant, striped, hover, and stack onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :customized)

    assert attr(document, :table, "data-size") == ["lg"]
    assert attr(document, :table, "data-variant") == ["outlined"]
    assert attr(document, :table, "data-striped") == [""]
    assert attr(document, :table, "data-hover") == []
    assert attr(document, :table, "data-stack") == [""]
  end

  test "maps the surface variant", %{wrapper: wrapper} do
    document = render(wrapper, :surface)

    assert attr(document, :table, "data-variant") == ["surface"]
  end

  test "renders rows and cells from the data mode", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    rows = LazyHTML.query(document, ~s([data-part="row"]))
    assert Enum.count(rows) == 2

    cells = LazyHTML.query(document, ~s([data-part="cell"]))
    assert Enum.count(cells) == 2
    assert FlintUI.TestDOM.text(document, ~s([data-part="body"])) =~ "Ada"
    assert FlintUI.TestDOM.text(document, ~s([data-part="body"])) =~ "Grace"
  end

  test "forwards the empty slot", %{wrapper: wrapper} do
    document = render(wrapper, :empty_rows)

    assert FlintUI.TestDOM.text(document, ~s([data-part="empty-cell"])) =~ "No orders yet."
  end
end
