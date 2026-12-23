defmodule FlintUI.Base.RadioGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.radio_group id="plan" name="plan" label="Plan" value="pro">
        <:radio value="free" label="Free" />
        <:radio value="pro" label="Pro" sublabel="Recommended" />
        <:radio value="team" label="Team" disabled />
      </.radio_group>
      """
    end

    def states(assigns) do
      ~H"""
      <.radio_group id="plan" name="plan" label="Plan" disabled required>
        <:radio value="free" label="Free" />
        <:radio value="pro" label="Pro" />
      </.radio_group>
      """
    end

    def described(assigns) do
      ~H"""
      <.radio_group
        id="plan"
        name="plan"
        label="Plan"
        description="Pick one."
        errors={["pick a plan"]}
      >
        <:radio value="free" label="Free" />
        <:radio value="pro" label="Pro" />
      </.radio_group>
      """
    end

    def with_errors(assigns) do
      ~H"""
      <.radio_group id="plan" name="plan" label="Plan" errors={["pick a plan"]}>
        <:radio value="free" label="Free" />
        <:radio value="pro" label="Pro" />
      </.radio_group>
      """
    end

    def option_details(assigns) do
      ~H"""
      <.radio_group id="plan" name="plan" label="Plan" value="pro">
        <:radio value="free" label="Free" />
        <:radio
          value="pro"
          label="Pro"
          sublabel="Recommended"
          description="Unlimited projects and priority support."
        >
          <span data-test="custom-label">Pro plan</span>
        </:radio>
      </.radio_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="radio_group"])
  @control ~s([data-part="control"])

  test "renders a fieldset with a legend and one radio per option" do
    document = render(&TestComponent.default/1)

    root = TestDOM.query(document, @root)
    assert LazyHTML.tag(root) == ["fieldset"]
    assert TestDOM.attr(document, @root, "data-part") == "root"

    assert TestDOM.count(document, ~s(#{@root} > legend)) == 1
    assert TestDOM.text(document, ~s(#{@root} > [data-part="label"])) == "Plan"

    assert TestDOM.count(document, ~s([data-part="options"] [data-element="radio"])) == 3
    assert TestDOM.count(document, @control) == 3

    # Every option shares the group name.
    assert TestDOM.attrs(document, @control, "name") == ["plan", "plan", "plan"]
  end

  test "the group value checks the matching option" do
    document = render(&TestComponent.default/1)

    checked = TestDOM.query(document, ~s(#{@control}[checked]))
    assert Enum.map(checked, &LazyHTML.attribute(&1, "value")) == [["pro"]]

    # An option can be disabled on its own.
    assert TestDOM.attr(document, ~s(#{@control}[value="team"]), "disabled") == ""
    assert TestDOM.attr(document, ~s(#{@control}[value="free"]), "disabled") == nil

    assert TestDOM.text(document, ~s([data-part="sublabel"])) == "Recommended"
  end

  test "disabled and required are exposed on the fieldset and the options" do
    document = render(&TestComponent.states/1)

    assert TestDOM.attr(document, @root, "disabled") == ""
    assert TestDOM.attr(document, @root, "data-disabled") == ""
    assert TestDOM.attr(document, @root, "data-required") == ""
    assert TestDOM.attr(document, @root, "aria-required") == "true"

    for value <- TestDOM.attrs(document, @control, "disabled") do
      assert value == ""
    end

    for value <- TestDOM.attrs(document, @control, "required") do
      assert value == ""
    end
  end

  test "renders group errors and links them to the fieldset" do
    document = render(&TestComponent.described/1)

    assert TestDOM.attr(document, @root, "data-invalid") == ""
    assert TestDOM.attr(document, @root, "aria-invalid") == "true"
    assert TestDOM.attr(document, @root, "aria-describedby") == "plan-description plan-error-1"

    assert TestDOM.text(document, ~s([data-part="description"])) == "Pick one."
    assert TestDOM.count(document, ~s([data-part="error"])) == 1
    assert TestDOM.text(document, ~s([data-part="error"])) =~ "pick a plan"
    assert TestDOM.attr(document, ~s([data-part="error_icon"]), "aria-hidden") == "true"
  end

  test "every rendered part attribute is declared in the schema" do
    # "for" is rendered on the nested FlintUI.Base.Radio labels, which the
    # descendant part selectors also match; it belongs to Radio's schema.
    # "class" mirrors the public prop on the native fieldset.
    scenarios = [
      {&TestComponent.default/1, ["for", "class"]},
      # "disabled" mirrors the public prop on the native fieldset.
      {&TestComponent.states/1, ["for", "class", "disabled"]},
      {&TestComponent.described/1, ["for", "class"]},
      {&TestComponent.with_errors/1, ["for", "class"]},
      {&TestComponent.option_details/1, ["for", "class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.RadioGroup, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    group = FlintUI.Base.RadioGroup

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

    with_errors = render(&TestComponent.with_errors/1)
    PartsContract.assert_state(group, with_errors, "invalid")
    PartsContract.assert_state(group, with_errors, "disabled", false)
    PartsContract.assert_state(group, with_errors, "required", false)

    option_details = render(&TestComponent.option_details/1)

    for name <- ~w(disabled invalid required) do
      PartsContract.assert_state(group, option_details, name, false)
    end
  end
end
