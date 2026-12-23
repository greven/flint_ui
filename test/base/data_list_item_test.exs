defmodule FlintUI.Base.DataListItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.PartsContract

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.data_list>
        <.data_list_item class="custom" id="name-row" data-testid="row">
          <:label class="label-class">Name</:label>
          <:value>John Doe</:value>
        </.data_list_item>
      </.data_list>
      """
    end

    def vertical(assigns) do
      ~H"""
      <.data_list>
        <.data_list_item orientation="vertical">
          <:label>Name</:label>
          <:value>John Doe</:value>
        </.data_list_item>
      </.data_list>
      """
    end

    def label_end(assigns) do
      ~H"""
      <.data_list>
        <.data_list_item label_position="end">
          <:label>Name</:label>
          <:value>John Doe</:value>
        </.data_list_item>
      </.data_list>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="data_list_item"]))

  test "renders a div grouping the label and value" do
    document = render(&TestComponent.default/1)

    assert LazyHTML.tag(root(document)) == ["div"]
    assert LazyHTML.attribute(root(document), "data-part") == ["root"]
    assert LazyHTML.attribute(root(document), "data-orientation") == ["horizontal"]
    assert LazyHTML.attribute(root(document), "data-label-position") == ["start"]

    label = LazyHTML.query(document, ~s([data-element="data_list_item"] > dt))
    value = LazyHTML.query(document, ~s([data-element="data_list_item"] > dd))

    assert LazyHTML.attribute(label, "data-part") == ["label"]
    assert LazyHTML.attribute(value, "data-part") == ["value"]
    assert label |> LazyHTML.text() |> String.trim() == "Name"
    assert value |> LazyHTML.text() |> String.trim() == "John Doe"
  end

  test "maps orientation onto the item root" do
    document = render(&TestComponent.vertical/1)

    assert LazyHTML.attribute(root(document), "data-orientation") == ["vertical"]
  end

  test "maps label_position onto the item root without changing the DOM order" do
    document = render(&TestComponent.label_end/1)

    assert LazyHTML.attribute(root(document), "data-label-position") == ["end"]

    assert document
           |> LazyHTML.query(~s([data-element="data_list_item"] > *))
           |> LazyHTML.attribute("data-part") == ["label", "value"]
  end

  test "forwards class and rest attributes to the root and class to the slots" do
    document = render(&TestComponent.default/1)

    assert LazyHTML.attribute(root(document), "class") == ["custom"]
    assert LazyHTML.attribute(root(document), "id") == ["name-row"]
    assert LazyHTML.attribute(root(document), "data-testid") == ["row"]

    assert document
           |> LazyHTML.query(~s([data-element="data_list_item"] > dt))
           |> LazyHTML.attribute("class") == ["label-class"]
  end

  test "declares the item contract" do
    assert %FlintUI.Meta{name: :data_list_item, type: :data, status: :draft} =
             FlintUI.Base.DataListItem.meta()

    parts = FlintUI.Base.DataListItem.parts_attrs()
    assert Enum.find(parts[:root], &(&1.name == "[data-element]")).value == "data_list_item"
    assert Enum.find(parts[:label], &(&1.name == "[data-part]")).value == "label"
    assert Enum.find(parts[:value], &(&1.name == "[data-part]")).value == "value"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, ["class", "id", "data-testid"]},
      {&TestComponent.vertical/1, []},
      {&TestComponent.label_end/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.DataListItem, document, ignore: ignore)
    end
  end
end
