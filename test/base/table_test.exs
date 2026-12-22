defmodule FlintUI.Base.TableTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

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
  end

  defp render(fun, assigns \\ %{}) do
    render_component(fun, assigns) |> TestDOM.parse()
  end

  @root ~s([data-element="table"])

  @rows [
    %{id: 1, customer: "Ada", amount: "10"},
    %{id: 2, customer: "Grace", amount: "20"}
  ]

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
end
