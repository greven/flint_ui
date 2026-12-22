defmodule FlintUI.Base.SwitchGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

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
end
