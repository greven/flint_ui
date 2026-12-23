defmodule FlintUI.Base.FieldGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.PartsContract

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def defaults(assigns) do
      ~H"""
      <.field_group id="account">
        <p>Email</p>
        <p>Password</p>
      </.field_group>
      """
    end

    def legend(assigns) do
      ~H"""
      <.field_group legend="Account">
        <p>Email</p>
      </.field_group>
      """
    end

    def described(assigns) do
      ~H"""
      <.field_group
        id="billing"
        legend="Billing"
        description="These details appear on your invoice."
        aria-describedby="billing-summary"
      >
        <p>Email</p>
      </.field_group>
      """
    end

    def attributed(assigns) do
      ~H"""
      <.field_group id="filters" role="group" aria-label="Filters" class="custom" data-testid="fields">
        <p>Email</p>
      </.field_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="field_group"]))
  defp attr(document, name), do: LazyHTML.attribute(root(document), name)

  test "renders a structural container with the field group hooks" do
    document = render(&TestComponent.defaults/1)

    assert LazyHTML.tag(root(document)) == ["div"]
    assert attr(document, "data-part") == ["root"]
    assert attr(document, "id") == ["account"]
    assert root(document) |> LazyHTML.text() |> String.split() == ["Email", "Password"]
  end

  test "legend renders a native fieldset and legend" do
    document = render(&TestComponent.legend/1)
    legend = LazyHTML.query(root(document), ~s([data-part="legend"]))

    assert LazyHTML.tag(root(document)) == ["fieldset"]
    assert LazyHTML.tag(legend) == ["legend"]
    assert LazyHTML.text(legend) == "Account"
  end

  test "description renders and links to the group" do
    document = render(&TestComponent.described/1)
    description = LazyHTML.query(root(document), ~s([data-part="description"]))

    assert LazyHTML.tag(description) == ["p"]
    assert LazyHTML.attribute(description, "id") == ["billing-description"]
    assert LazyHTML.text(description) == "These details appear on your invoice."

    assert attr(document, "aria-describedby") == [
             "billing-summary billing-description"
           ]
  end

  test "forwards rest attributes and classes" do
    document = render(&TestComponent.attributed/1)

    assert attr(document, "id") == ["filters"]
    assert attr(document, "role") == ["group"]
    assert attr(document, "aria-label") == ["Filters"]
    assert attr(document, "class") == ["custom"]
    assert attr(document, "data-testid") == ["fields"]
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.defaults/1, ["id"]},
      {&TestComponent.legend/1, []},
      {&TestComponent.described/1, ["id"]},
      {&TestComponent.attributed/1, ["id", "role", "aria-label", "class", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.FieldGroup, document, ignore: ignore)
    end
  end

  describe "metadata" do
    test "declares a documented contract" do
      assert %FlintUI.Meta{name: :field_group, type: :layout, status: :draft} =
               FlintUI.Base.FieldGroup.meta()

      parts = FlintUI.Base.FieldGroup.parts_attrs()

      assert %FlintUI.Meta.PartAttr{value: "field_group"} =
               Enum.find(parts[:root], &(&1.name == "[data-element]"))

      assert %FlintUI.Meta.PartAttr{value: "legend"} =
               Enum.find(parts[:legend], &(&1.name == "[data-part]"))
    end
  end
end
