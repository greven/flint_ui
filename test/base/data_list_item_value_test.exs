defmodule FlintUI.Base.DataListItemValueTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.PartsContract

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.data_list>
        <.data_list_item>
          <.data_list_item_label>Email</.data_list_item_label>
          <.data_list_item_value class="custom" data-testid="value">
            john@example.com
          </.data_list_item_value>
        </.data_list_item>
      </.data_list>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="data_list_item_value"]))

  test "renders a dd with its content" do
    document = render(&TestComponent.default/1)

    assert LazyHTML.tag(root(document)) == ["dd"]
    assert LazyHTML.attribute(root(document), "data-part") == ["value"]
    assert root(document) |> LazyHTML.text() |> String.trim() == "john@example.com"
  end

  test "forwards class and rest attributes" do
    document = render(&TestComponent.default/1)

    assert LazyHTML.attribute(root(document), "class") == ["custom"]
    assert LazyHTML.attribute(root(document), "data-testid") == ["value"]
  end

  test "declares the value contract" do
    assert %FlintUI.Meta{name: :data_list_item_value, type: :data, status: :draft} =
             FlintUI.Base.DataListItemValue.meta()

    parts = FlintUI.Base.DataListItemValue.parts_attrs()

    assert Enum.find(parts[:root], &(&1.name == "[data-element]")).value ==
             "data_list_item_value"

    assert Enum.find(parts[:root], &(&1.name == "[data-part]")).value == "value"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, ["class", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)

      PartsContract.assert_emitted_declared(FlintUI.Base.DataListItemValue, document,
        ignore: ignore
      )
    end
  end
end
