defmodule FlintUI.Base.SwitchGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.switch_group id="notifications" label="Notifications" description="Choose how we reach you.">
        <:switch name="email" label="Email" checked />
        <:switch name="sms" label="SMS" />
      </.switch_group>
      """
    end

    def states(assigns) do
      ~H"""
      <.switch_group id="notifications" label="Notifications" disabled required>
        <:switch name="email" label="Email" />
        <:switch name="sms" label="SMS" />
      </.switch_group>
      """
    end

    def described(assigns) do
      ~H"""
      <.switch_group id="notifications" label="Notifications" errors={["pick a channel"]}>
        <:switch name="email" label="Email" />
      </.switch_group>
      """
    end

    def option_extras(assigns) do
      ~H"""
      <.switch_group id="notifications" label="Notifications">
        <:switch
          name="email"
          label="Email"
          sublabel="Recommended"
          description="Account updates."
        />
      </.switch_group>
      """
    end

    def option_disabled(assigns) do
      ~H"""
      <.switch_group id="notifications" label="Notifications">
        <:switch name="email" label="Email" />
        <:switch name="sms" label="SMS" disabled />
      </.switch_group>
      """
    end

    def selected(assigns) do
      ~H"""
      <.switch_group id="notifications" label="Notifications">
        <:switch name="email" label="Email" value="true" />
        <:switch name="sms" label="SMS" value="false" />
      </.switch_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="switch_group"])
  @control ~s([data-part="control"])

  test "renders a fieldset with a legend and one switch per option" do
    document = render(&TestComponent.default/1)

    root = TestDOM.query(document, @root)
    assert LazyHTML.tag(root) == ["fieldset"]
    assert TestDOM.attr(document, @root, "data-part") == "root"

    assert TestDOM.text(document, ~s(#{@root} > [data-part="label"])) == "Notifications"

    assert TestDOM.text(document, ~s(#{@root} > [data-part="description"])) ==
             "Choose how we reach you."

    assert TestDOM.count(document, ~s([data-part="options"] [data-element="switch"])) == 2
    assert TestDOM.count(document, @control) == 2

    # Each switch keeps its own name and checked state.
    assert TestDOM.attrs(document, @control, "name") == ["email", "sms"]

    checked = TestDOM.query(document, ~s(#{@control}[checked]))
    assert Enum.map(checked, &LazyHTML.attribute(&1, "name")) == [["email"]]
  end

  test "a disabled group disables the fieldset and every option" do
    document = render(&TestComponent.states/1)

    assert TestDOM.attr(document, @root, "disabled") == ""
    assert TestDOM.attr(document, @root, "data-disabled") == ""
    assert TestDOM.attr(document, @root, "data-required") == ""
    assert TestDOM.attr(document, @root, "aria-required") == "true"

    assert TestDOM.attrs(document, @control, "disabled") == ["", ""]
  end

  test "renders group errors and links them to the fieldset" do
    document = render(&TestComponent.described/1)

    assert TestDOM.attr(document, @root, "data-invalid") == ""
    assert TestDOM.attr(document, @root, "aria-invalid") == "true"
    assert TestDOM.attr(document, @root, "aria-describedby") == "notifications-error-1"

    assert TestDOM.count(document, ~s([data-part="error"])) == 1
    assert TestDOM.text(document, ~s([data-part="error"])) =~ "pick a channel"
    assert TestDOM.attr(document, ~s([data-part="error_icon"]), "aria-hidden") == "true"
  end

  test "every rendered part attribute is declared in the schema" do
    # Nested options render FlintUI.Base.Switch parts inside the group root;
    # their attributes (e.g. `for` on the switch labels) belong to that
    # module's schema, not the group's. `class` and `disabled` merely mirror
    # public props on the group root.
    nested_switch = ["for"]
    root_props = ["class" | nested_switch]

    scenarios = [
      {&TestComponent.default/1, root_props},
      {&TestComponent.states/1, ["disabled" | root_props]},
      {&TestComponent.described/1, root_props},
      {&TestComponent.option_extras/1, root_props},
      {&TestComponent.option_disabled/1, root_props},
      {&TestComponent.selected/1, root_props}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.SwitchGroup, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    group = FlintUI.Base.SwitchGroup

    default = render(&TestComponent.default/1)

    for name <- ~w(disabled invalid required) do
      PartsContract.assert_state(group, default, name, false)
    end

    states = render(&TestComponent.states/1)
    PartsContract.assert_state(group, states, "disabled")
    PartsContract.assert_state(group, states, "required")
    PartsContract.assert_state(group, states, "invalid", false)

    described = render(&TestComponent.described/1)
    PartsContract.assert_state(group, described, "invalid")
    PartsContract.assert_state(group, described, "disabled", false)
    PartsContract.assert_state(group, described, "required", false)

    # An option disabled on its own does not mark the group disabled.
    option_disabled = render(&TestComponent.option_disabled/1)
    PartsContract.assert_state(group, option_disabled, "disabled", false)
  end
end
