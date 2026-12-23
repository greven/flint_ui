defmodule FlintUI.Base.DataListTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.PartsContract

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def defaults(assigns) do
      ~H"""
      <.data_list>
        <.data_list_item>
          <.data_list_item_label>Name</.data_list_item_label>
          <.data_list_item_value>John Doe</.data_list_item_value>
        </.data_list_item>
        <.data_list_item>
          <.data_list_item_label>Email</.data_list_item_label>
          <.data_list_item_value>john@example.com</.data_list_item_value>
        </.data_list_item>
      </.data_list>
      """
    end

    def configured(assigns) do
      ~H"""
      <.data_list
        size="sm"
        orientation="horizontal"
        divided
        class="custom"
        data-testid="facts"
      >
        <.data_list_item>
          <.data_list_item_label>Role</.data_list_item_label>
          <.data_list_item_value>Engineer</.data_list_item_value>
        </.data_list_item>
        <.data_list_item>
          <.data_list_item_label>Location</.data_list_item_label>
          <.data_list_item_value>London</.data_list_item_value>
        </.data_list_item>
      </.data_list>
      """
    end

    def divided(assigns) do
      ~H"""
      <.data_list divided>
        <.data_list_item>
          <.data_list_item_label>Role</.data_list_item_label>
          <.data_list_item_value>Engineer</.data_list_item_value>
        </.data_list_item>
      </.data_list>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="data_list"]))
  defp attr(document, name), do: LazyHTML.attribute(root(document), name)

  test "renders a native description list with the data list hooks" do
    document = render(&TestComponent.defaults/1)

    assert LazyHTML.tag(root(document)) == ["dl"]
    assert attr(document, "data-part") == ["root"]
    assert attr(document, "data-size") == ["md"]
    assert attr(document, "data-orientation") == ["vertical"]
    assert attr(document, "data-divided") == []

    labels = document |> LazyHTML.query("dt") |> Enum.map(&(LazyHTML.text(&1) |> String.trim()))
    values = document |> LazyHTML.query("dd") |> Enum.map(&(LazyHTML.text(&1) |> String.trim()))

    assert labels == ["Name", "Email"]
    assert values == ["John Doe", "john@example.com"]
  end

  test "maps size and orientation onto root hooks" do
    document = render(&TestComponent.configured/1)

    assert attr(document, "data-size") == ["sm"]
    assert attr(document, "data-orientation") == ["horizontal"]
    assert attr(document, "data-divided") == []
  end

  test "applies divided only to a vertical list" do
    document = render(&TestComponent.divided/1)

    assert attr(document, "data-orientation") == ["vertical"]
    assert attr(document, "data-divided") == [""]
  end

  test "forwards class and rest attributes" do
    document = render(&TestComponent.configured/1)

    assert attr(document, "class") == ["custom"]
    assert attr(document, "data-testid") == ["facts"]
  end

  test "declares the data list contract" do
    assert %FlintUI.Meta{name: :data_list, type: :data, status: :draft} =
             FlintUI.Base.DataList.meta()

    parts = FlintUI.Base.DataList.parts_attrs()

    assert Enum.find(parts[:root], &(&1.name == "[data-element]")).value == "data_list"

    assert Enum.find(parts[:root], &(&1.name == "[data-orientation]")).value ==
             ~s("horizontal" | "vertical")
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.defaults/1, []},
      {&TestComponent.configured/1, ["class", "data-testid"]},
      {&TestComponent.divided/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.DataList, document, ignore: ignore)
    end
  end
end
