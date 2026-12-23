defmodule FlintUI.Base.TableTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def markup(assigns) do
      ~H"""
      <.table id="invoice" caption="Invoice lines">
        <thead>
          <tr>
            <th scope="col">Item</th>
          </tr>
        </thead>
        <tbody>
          <tr>
            <td>Widget</td>
          </tr>
        </tbody>
      </.table>
      """
    end

    def data(assigns) do
      ~H"""
      <.table id="orders" rows={@rows} row_id={&"order-#{&1.id}"} caption="Recent orders">
        <:col :let={order} label="Customer">{order.customer}</:col>
        <:col :let={order} label="Amount" align="end">{order.amount}</:col>
      </.table>
      """
    end

    def empty(assigns) do
      ~H"""
      <.table id="orders" rows={@rows} row_id={&"order-#{&1.id}"}>
        <:col :let={order} label="Customer">{order.customer}</:col>
        <:col :let={order} label="Amount">{order.amount}</:col>
        <:empty>No orders yet.</:empty>
      </.table>
      """
    end

    def loading(assigns) do
      ~H"""
      <.table id="orders" rows={@rows} row_id={&"order-#{&1.id}"} loading>
        <:col :let={order} label="Customer">{order.customer}</:col>
      </.table>
      """
    end

    def sortable(assigns) do
      ~H"""
      <.table id="orders" rows={@rows} row_id={&"order-#{&1.id}"} on_sort="sort_orders">
        <:col :let={order} label="Customer" id="customer" sortable sorted direction="asc">
          {order.customer}
        </:col>
      </.table>
      """
    end

    def selectable(assigns) do
      ~H"""
      <.table
        id="orders"
        rows={@rows}
        row_id={&"order-#{&1.id}"}
        selectable
        selected={@selected}
        on_select="select_order"
      >
        <:col :let={order} label="Customer">{order.customer}</:col>
      </.table>
      """
    end

    def selectable_all(assigns) do
      ~H"""
      <.table
        id="orders"
        rows={@rows}
        row_id={&"order-#{&1.id}"}
        selectable
        selected={@selected}
        select_name="selected[]"
        on_select="select_order"
      >
        <:col :let={order} label="Customer">{order.customer}</:col>
      </.table>
      """
    end

    def selectable_empty(assigns) do
      ~H"""
      <.table id="orders" rows={@rows} row_id={&"order-#{&1.id}"} selectable on_select="select_order">
        <:col :let={order} label="Customer">{order.customer}</:col>
      </.table>
      """
    end

    def expandable(assigns) do
      ~H"""
      <.table
        id="orders"
        rows={@rows}
        row_id={&"order-#{&1.id}"}
        expandable
        expanded={@expanded}
        on_expand="toggle_order"
      >
        <:col :let={order} label="Customer">{order.customer}</:col>
        <:detail :let={order}>Detail for {order.customer}</:detail>
      </.table>
      """
    end

    def grouped(assigns) do
      ~H"""
      <.table id="orders" rows={@rows} row_id={&"order-#{&1.id}"} group_by={& &1.status}>
        <:col :let={order} label="Customer">{order.customer}</:col>
        <:group :let={%{key: key}}>{key}</:group>
      </.table>
      """
    end

    def rich(assigns) do
      ~H"""
      <.table id="orders" rows={@rows} row_id={&"order-#{&1.id}"}>
        <:col
          :let={order}
          label="Customer"
          scope="row"
          width="12rem"
          header_class="head"
          cell_class="cell"
        >
          {order.customer}
        </:col>
        <:col :let={order} label="Amount" align="end">{order.amount}</:col>
        <:action :let={order}>
          <button type="button">View {order.id}</button>
        </:action>
        <:footer>
          <tr>
            <td colspan="3">Total</td>
          </tr>
        </:footer>
      </.table>
      """
    end

    def clickable(assigns) do
      ~H"""
      <.table
        id="orders"
        rows={@rows}
        row_id={&"order-#{&1.id}"}
        row_click={fn _ -> Phoenix.LiveView.JS.push("pick") end}
      >
        <:col :let={order} label="Customer" scope="row">{order.customer}</:col>
        <:col :let={order} label="Amount">{order.amount}</:col>
        <:action :let={_order}>
          <button type="button">View</button>
        </:action>
      </.table>
      """
    end
  end

  defp render(fun, assigns \\ %{}) do
    render_component(fun, assigns) |> TestDOM.parse()
  end

  @root ~s([data-element="table"])

  @rows [
    %{id: 1, customer: "Ada", amount: "10"},
    %{id: 2, customer: "Grace", amount: "20"}
  ]

  @grouped_rows [
    %{id: 1, customer: "Ada", status: "open"},
    %{id: 2, customer: "Grace", status: "closed"},
    %{id: 3, customer: "Linus", status: "open"}
  ]

  # The generated column header always renders class and style hooks (from the
  # `header_class` and `width` slot attrs), so data-mode scenarios ignore them.
  @column_ignores ["class", "style"]

  test "markup mode renders the scroll container and the native table content" do
    document = render(&TestComponent.markup/1)

    assert TestDOM.count(document, @root) == 1
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.attr(document, @root, "data-mode") == "markup"
    # The scroll container is focusable by default.
    assert TestDOM.attr(document, @root, "tabindex") == "0"

    assert TestDOM.count(document, ~s([data-part="table"])) == 1
    assert TestDOM.count(document, ~s([data-part="table"] thead)) == 1
    assert TestDOM.count(document, ~s([data-part="table"] tbody)) == 1
    assert TestDOM.text(document, ~s([data-part="table"] tbody)) =~ "Widget"

    assert TestDOM.text(document, ~s([data-part="caption"])) == "Invoice lines"
    assert TestDOM.attr(document, ~s([data-part="caption"]), "data-caption-side") == "top"
  end

  test "data mode renders headers and rows from the column slots" do
    document = render(&TestComponent.data/1, %{rows: @rows})

    assert TestDOM.attr(document, @root, "data-mode") == "data"

    # Column headers are native th cells with scope=col.
    headers = TestDOM.query(document, ~s([data-part="column"]))
    assert Enum.count(headers) == 2
    assert TestDOM.attrs(document, ~s([data-part="column"]), "scope") == ["col", "col"]
    assert TestDOM.text(document, ~s([data-part="head"])) =~ "Customer"
    assert TestDOM.text(document, ~s([data-part="head"])) =~ "Amount"

    # The body carries the table id and one row per item, with row ids.
    assert TestDOM.attr(document, ~s([data-part="body"]), "id") == "orders"
    assert TestDOM.count(document, ~s([data-part="row"])) == 2
    assert TestDOM.attrs(document, ~s([data-part="row"]), "id") == ["order-1", "order-2"]

    # Cells carry the column alignment hook.
    assert TestDOM.count(document, ~s([data-part="cell"])) == 4

    assert TestDOM.attr(document, ~s([data-part="cell"][data-align="end"]), "data-label") ==
             "Amount"

    assert TestDOM.text(document, ~s([data-part="body"])) =~ "Ada"
    assert TestDOM.text(document, ~s([data-part="body"])) =~ "Grace"
  end

  test "renders the empty row spanning every column" do
    document = render(&TestComponent.empty/1, %{rows: []})

    assert TestDOM.count(document, ~s([data-part="row"])) == 0
    assert TestDOM.count(document, ~s([data-part="empty"])) == 1

    cell = ~s([data-part="empty-cell"])
    assert TestDOM.attr(document, cell, "colspan") == "2"
    assert TestDOM.text(document, cell) == "No orders yet."
  end

  test "loading marks the table busy and announces a status" do
    document = render(&TestComponent.loading/1, %{rows: @rows})

    assert TestDOM.attr(document, @root, "data-loading") == ""
    assert TestDOM.attr(document, ~s([data-part="table"]), "aria-busy") == "true"
    assert TestDOM.count(document, ~s([data-part="loading-row"])) == 1

    status = ~s([data-part="status"])
    assert TestDOM.attr(document, status, "role") == "status"
    assert TestDOM.text(document, status) == "Loading"

    # Rows already rendered stay visible.
    assert TestDOM.count(document, ~s([data-part="row"])) == 2
  end

  test "a sortable column renders a sort button and aria-sort" do
    document = render(&TestComponent.sortable/1, %{rows: @rows})

    column = ~s([data-part="column"])
    assert TestDOM.attr(document, column, "data-sortable") == ""
    assert TestDOM.attr(document, column, "aria-sort") == "ascending"

    button = ~s([data-part="sort-button"])
    assert TestDOM.attr(document, button, "type") == "button"
    assert TestDOM.text(document, button) =~ "Customer"

    indicator = ~s([data-part="sort-indicator"])
    assert TestDOM.attr(document, indicator, "data-direction") == "asc"
    assert TestDOM.attr(document, indicator, "aria-hidden") == "true"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.markup/1, %{}, []},
      {&TestComponent.data/1, %{rows: @rows}, @column_ignores},
      {&TestComponent.empty/1, %{rows: []}, @column_ignores},
      {&TestComponent.loading/1, %{rows: @rows}, @column_ignores},
      {&TestComponent.sortable/1, %{rows: @rows}, @column_ignores},
      {&TestComponent.selectable/1, %{rows: @rows, selected: ["order-1"]}, @column_ignores},
      {&TestComponent.selectable_all/1, %{rows: @rows, selected: ["order-1", "order-2"]},
       @column_ignores},
      {&TestComponent.selectable_empty/1, %{rows: []}, @column_ignores},
      {&TestComponent.expandable/1, %{rows: @rows, expanded: ["order-1"]}, @column_ignores},
      {&TestComponent.grouped/1, %{rows: @grouped_rows}, @column_ignores},
      {&TestComponent.rich/1, %{rows: @rows}, @column_ignores},
      {&TestComponent.clickable/1, %{rows: @rows}, @column_ignores}
    ]

    for {fun, assigns, ignore} <- scenarios do
      document = render(fun, assigns)
      PartsContract.assert_emitted_declared(FlintUI.Base.Table, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    table = FlintUI.Base.Table

    default = render(&TestComponent.data/1, %{rows: @rows})

    for name <- ~w(selected some-selected expanded sorted) do
      PartsContract.assert_state(table, default, name, false)
    end

    selectable = render(&TestComponent.selectable/1, %{rows: @rows, selected: ["order-1"]})
    PartsContract.assert_state(table, selectable, "selected")
    PartsContract.assert_state(table, selectable, "some-selected")
    PartsContract.assert_state(table, selectable, "expanded", false)
    PartsContract.assert_state(table, selectable, "sorted", false)

    selectable_all =
      render(&TestComponent.selectable_all/1, %{rows: @rows, selected: ["order-1", "order-2"]})

    PartsContract.assert_state(table, selectable_all, "some-selected", false)

    selectable_empty = render(&TestComponent.selectable_empty/1, %{rows: []})
    PartsContract.assert_state(table, selectable_empty, "selected", false)
    PartsContract.assert_state(table, selectable_empty, "some-selected", false)

    expandable = render(&TestComponent.expandable/1, %{rows: @rows, expanded: ["order-1"]})
    PartsContract.assert_state(table, expandable, "expanded")
    PartsContract.assert_state(table, expandable, "selected", false)
    PartsContract.assert_state(table, expandable, "sorted", false)

    sortable = render(&TestComponent.sortable/1, %{rows: @rows})
    PartsContract.assert_state(table, sortable, "sorted")
    PartsContract.assert_state(table, sortable, "selected", false)
    PartsContract.assert_state(table, sortable, "expanded", false)
  end
end
