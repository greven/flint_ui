defmodule FlintUI.Base.SwitchTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.switch id="notifications" name="notifications" label="Enable notifications" />
      """
    end

    def checked(assigns) do
      ~H"""
      <.switch id="notifications" name="notifications" label="Enable notifications" checked />
      """
    end

    def state_labels(assigns) do
      ~H"""
      <.switch id="wifi" name="wifi" label="Wi-Fi">
        <:on>ON</:on>
        <:off>OFF</:off>
      </.switch>
      """
    end

    def described(assigns) do
      ~H"""
      <.switch
        id="notifications"
        name="notifications"
        label="Enable notifications"
        description="Important updates only."
        errors={["must be on"]}
      />
      """
    end

    def states(assigns) do
      ~H"""
      <.switch id="notifications" name="notifications" label="Enable notifications" disabled required />
      """
    end

    def with_sublabel(assigns) do
      ~H"""
      <.switch
        id="notifications"
        name="notifications"
        label="Enable notifications"
        sublabel="Recommended"
      />
      """
    end

    def with_inner_block(assigns) do
      ~H"""
      <.switch id="notifications" name="notifications">
        Custom <span data-test="label-content">label</span>
      </.switch>
      """
    end

    def no_mirror(assigns) do
      ~H"""
      <.switch
        id="notifications"
        name="notifications"
        label="Enable notifications"
        unchecked_value={nil}
      />
      """
    end

    def checked_by_value(assigns) do
      ~H"""
      <.switch
        id="notifications"
        name="notifications"
        label="Enable notifications"
        value="yes"
        checked_value="yes"
      />
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.switch
        id="notifications"
        name="notifications"
        label="Enable notifications"
        tabindex="0"
        aria-label="Notifications"
      />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="switch"])
  @control ~s([data-part="control"])

  test "renders the root, the native switch control, and the hidden mirror" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @root) == 1
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.attr(document, @root, "data-disabled") == nil
    assert TestDOM.attr(document, @root, "data-invalid") == nil
    assert TestDOM.attr(document, @root, "data-required") == nil

    # The native checkbox carries the switch role.
    assert TestDOM.attr(document, @control, "type") == "checkbox"
    assert TestDOM.attr(document, @control, "role") == "switch"
    assert TestDOM.attr(document, @control, "id") == "notifications"
    assert TestDOM.attr(document, @control, "name") == "notifications"
    assert TestDOM.attr(document, @control, "value") == "true"
    assert TestDOM.attr(document, @control, "checked") == nil

    # The label wraps the control and points at it with for.
    assert TestDOM.attr(document, ~s([data-part="label"]), "for") == "notifications"
    assert TestDOM.count(document, ~s([data-part="label"] #{@control})) == 1
    assert TestDOM.text(document, ~s([data-part="label_text"])) == "Enable notifications"

    # The thumb is decorative.
    assert TestDOM.attr(document, ~s([data-part="thumb"]), "aria-hidden") == "true"

    # An unchecked switch still submits through the hidden mirror.
    hidden = ~s(input[type="hidden"])
    assert TestDOM.count(document, hidden) == 1
    assert TestDOM.attr(document, hidden, "name") == "notifications"
    assert TestDOM.attr(document, hidden, "value") == "false"
  end

  test "checked turns the switch on" do
    document = render(&TestComponent.checked/1)

    assert TestDOM.attr(document, @control, "checked") == ""
  end

  test "renders the on and off state labels as decorative parts" do
    document = render(&TestComponent.state_labels/1)

    assert TestDOM.text(document, ~s([data-part="on-state"])) == "ON"
    assert TestDOM.attr(document, ~s([data-part="on-state"]), "aria-hidden") == "true"
    assert TestDOM.text(document, ~s([data-part="off-state"])) == "OFF"
    assert TestDOM.attr(document, ~s([data-part="off-state"]), "aria-hidden") == "true"
  end

  test "description and errors are linked with aria-describedby" do
    document = render(&TestComponent.described/1)

    assert TestDOM.attr(document, @root, "data-invalid") == ""
    assert TestDOM.attr(document, @control, "aria-invalid") == "true"

    assert TestDOM.attr(document, @control, "aria-describedby") ==
             "notifications-description notifications-error-1"

    assert TestDOM.text(document, ~s([data-part="description"])) == "Important updates only."
    assert TestDOM.count(document, ~s([data-part="error"])) == 1
    assert TestDOM.text(document, ~s([data-part="error"])) =~ "must be on"
  end

  test "disabled and required map to data hooks and native attributes" do
    document = render(&TestComponent.states/1)

    assert TestDOM.attr(document, @root, "data-disabled") == ""
    assert TestDOM.attr(document, @root, "data-required") == ""
    assert TestDOM.attr(document, @control, "disabled") == ""
    assert TestDOM.attr(document, @control, "required") == ""
    assert TestDOM.attr(document, ~s(input[type="hidden"]), "disabled") == ""
  end

  test "every rendered part attribute is declared in the schema" do
    # The root template always renders class={@class} (empty when not passed).
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.checked/1, ["class"]},
      {&TestComponent.checked_by_value/1, ["class"]},
      {&TestComponent.state_labels/1, ["class"]},
      # native-control attributes that mirror public props, not schema metadata
      {&TestComponent.states/1, ["class", "disabled", "required"]},
      {&TestComponent.described/1, ["class"]},
      {&TestComponent.with_sublabel/1, ["class"]},
      {&TestComponent.with_inner_block/1, ["class"]},
      # caller-supplied :rest attributes pass through to the native control
      {&TestComponent.with_rest/1, ["class", "tabindex", "aria-label"]},
      {&TestComponent.no_mirror/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Switch, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    switch = FlintUI.Base.Switch

    default = render(&TestComponent.default/1)

    for name <- ~w(disabled invalid required) do
      PartsContract.assert_state(switch, default, name, false)
    end

    states = render(&TestComponent.states/1)
    PartsContract.assert_state(switch, states, "disabled")
    PartsContract.assert_state(switch, states, "required")
    PartsContract.assert_state(switch, states, "invalid", false)

    described = render(&TestComponent.described/1)
    PartsContract.assert_state(switch, described, "invalid")
    PartsContract.assert_state(switch, described, "disabled", false)
    PartsContract.assert_state(switch, described, "required", false)

    checked = render(&TestComponent.checked/1)

    for name <- ~w(disabled invalid required) do
      PartsContract.assert_state(switch, checked, name, false)
    end
  end
end
