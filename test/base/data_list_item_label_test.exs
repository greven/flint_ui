defmodule FlintUI.Base.DataListItemLabelTest do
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
          <.data_list_item_label class="custom" data-testid="label">Email</.data_list_item_label>
          <.data_list_item_value>john@example.com</.data_list_item_value>
        </.data_list_item>
      </.data_list>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="data_list_item_label"]))

  test "renders a dt with its content" do
    document = render(&TestComponent.default/1)

    assert LazyHTML.tag(root(document)) == ["dt"]
    assert LazyHTML.attribute(root(document), "data-part") == ["label"]
    assert root(document) |> LazyHTML.text() |> String.trim() == "Email"
  end

  test "forwards class and rest attributes" do
    document = render(&TestComponent.default/1)

    assert LazyHTML.attribute(root(document), "class") == ["custom"]
    assert LazyHTML.attribute(root(document), "data-testid") == ["label"]
  end

  test "declares the label contract" do
    assert %FlintUI.Meta{name: :data_list_item_label, type: :data, status: :draft} =
             FlintUI.Base.DataListItemLabel.meta()

    parts = FlintUI.Base.DataListItemLabel.parts_attrs()

    assert Enum.find(parts[:root], &(&1.name == "[data-element]")).value ==
             "data_list_item_label"

    assert Enum.find(parts[:root], &(&1.name == "[data-part]")).value == "label"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, ["class", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)

      PartsContract.assert_emitted_declared(FlintUI.Base.DataListItemLabel, document,
        ignore: ignore
      )
    end
  end
end
