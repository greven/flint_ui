defmodule FlintUI.Base.CheckboxGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def invalid(assigns) do
      ~H"""
      <.checkbox_group id="languages" name="languages" label="Languages" errors={["is required"]}>
        <:checkbox value="elixir" label="Elixir" />
      </.checkbox_group>
      """
    end

    def with_description(assigns) do
      ~H"""
      <.checkbox_group
        id="languages"
        name="languages"
        label="Languages"
        description="Pick the languages you reach for first."
      >
        <:checkbox value="elixir" label="Elixir" />
      </.checkbox_group>
      """
    end

    def option_extras(assigns) do
      ~H"""
      <.checkbox_group id="languages" name="languages" label="Languages">
        <:checkbox
          value="elixir"
          label="Elixir"
          sublabel="Recommended"
          description="A dynamic language for the BEAM."
        />
      </.checkbox_group>
      """
    end

    def option_disabled(assigns) do
      ~H"""
      <.checkbox_group id="languages" name="languages" label="Languages">
        <:checkbox value="elixir" label="Elixir" />
        <:checkbox value="rust" label="Rust" disabled />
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

  test "every rendered part attribute is declared in the schema" do
    # "for" belongs to the nested option labels; "class" mirrors the public prop
    # on the root fieldset, which renders it even when empty.
    scenarios = [
      {&TestComponent.default/1, ["for", "class"]},
      {&TestComponent.with_value/1, ["for", "class"]},
      # the root fieldset also mirrors the disabled prop
      {&TestComponent.disabled/1, ["for", "class", "disabled"]},
      {&TestComponent.required/1, ["for", "class"]},
      {&TestComponent.invalid/1, ["for", "class"]},
      {&TestComponent.with_description/1, ["for", "class"]},
      {&TestComponent.option_extras/1, ["for", "class"]},
      {&TestComponent.option_disabled/1, ["for", "class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.CheckboxGroup, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    group = FlintUI.Base.CheckboxGroup

    default = render(&TestComponent.default/1)

    for name <- ~w(disabled invalid required) do
      PartsContract.assert_state(group, default, name, false)
    end

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(group, disabled, "disabled")
    PartsContract.assert_state(group, disabled, "invalid", false)
    PartsContract.assert_state(group, disabled, "required", false)

    required = render(&TestComponent.required/1)
    PartsContract.assert_state(group, required, "required")
    PartsContract.assert_state(group, required, "disabled", false)
    PartsContract.assert_state(group, required, "invalid", false)

    invalid = render(&TestComponent.invalid/1)
    PartsContract.assert_state(group, invalid, "invalid")
    PartsContract.assert_state(group, invalid, "disabled", false)
    PartsContract.assert_state(group, invalid, "required", false)

    # an option disabled on its own does not mark the group disabled
    option_disabled = render(&TestComponent.option_disabled/1)
    PartsContract.assert_state(group, option_disabled, "disabled", false)
  end
end
