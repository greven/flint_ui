defmodule FlintUI.Base.RadioGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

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
end
