defmodule FlintUI.Base.CheckboxGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.checkbox_group id="languages" name="languages" label="Programming languages">
        <:checkbox value="elixir" label="Elixir" />
        <:checkbox value="rust" label="Rust" />
        <:checkbox value="typescript" label="TypeScript" disabled />
      </.checkbox_group>
      """
    end

    def with_value(assigns) do
      ~H"""
      <.checkbox_group id="languages" name="languages" label="Languages" value={["elixir", "rust"]}>
        <:checkbox value="elixir" label="Elixir" />
        <:checkbox value="rust" label="Rust" />
        <:checkbox value="typescript" label="TypeScript" />
      </.checkbox_group>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.checkbox_group id="languages" name="languages" label="Languages" disabled>
        <:checkbox value="elixir" label="Elixir" />
      </.checkbox_group>
      """
    end

    def required(assigns) do
      ~H"""
      <.checkbox_group id="languages" name="languages" label="Languages" required>
        <:checkbox value="elixir" label="Elixir" />
      </.checkbox_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a fieldset with a legend and named options" do
    document = render(&TestComponent.default/1)
    root = ~s(fieldset[data-element="checkbox_group"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.count(document, ~s(legend[data-part="label"])) == 1
    assert TestDOM.text(document, ~s(legend[data-part="label"])) == "Programming languages"
    assert TestDOM.count(document, ~s([data-part="options"] [data-element="checkbox"])) == 3
  end

  test "appends the list suffix to the option names" do
    document = render(&TestComponent.default/1)
    controls = TestDOM.query(document, ~s([data-part="control"]))

    names = Enum.map(controls, &LazyHTML.attribute(&1, "name"))
    assert names == [["languages[]"], ["languages[]"], ["languages[]"]]
  end

  test "checks the options whose values are in the value list" do
    document = render(&TestComponent.with_value/1)
    checked = TestDOM.query(document, ~s([data-part="control"][checked]))

    values = Enum.map(checked, &LazyHTML.attribute(&1, "value"))
    assert values == [["elixir"], ["rust"]]
  end

  test "an option can be disabled on its own" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, ~s([data-part="control"][value="typescript"][disabled])) == 1
  end

  test "a disabled group disables the fieldset" do
    document = render(&TestComponent.disabled/1)
    root = ~s(fieldset[data-element="checkbox_group"])

    assert TestDOM.attr(document, root, "disabled") == ""
    assert TestDOM.attr(document, root, "data-disabled") == ""
  end

  test "required is exposed on the group" do
    document = render(&TestComponent.required/1)
    root = ~s(fieldset[data-element="checkbox_group"])

    assert TestDOM.attr(document, root, "aria-required") == "true"
    assert TestDOM.attr(document, root, "data-required") == ""
  end
end
