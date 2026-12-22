defmodule FlintUI.Base.InputTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def text_input(assigns) do
      ~H"""
      <.input
        id={@id}
        name={@name}
        label={@label}
        description={@description}
        help={@help}
        value={@value}
        type={@type}
        errors={@errors}
      />
      """
    end

    def with_slots(assigns) do
      ~H"""
      <.input name="search" label="Search">
        <:inner_prefix><span data-test="prefix">@</span></:inner_prefix>
        <:inner_suffix><span data-test="suffix">.com</span></:inner_suffix>
      </.input>
      """
    end

    def select_input(assigns) do
      ~H"""
      <.input
        name="role"
        label="Role"
        type="select"
        options={[Admin: "admin", User: "user"]}
        value="user"
        prompt="Select a role"
      />
      """
    end

    def checkbox_input(assigns) do
      ~H"""
      <.input name="remember_me" label="Remember me" type="checkbox" value="true" />
      """
    end
  end

  defp render(fun, assigns \\ %{}) do
    render_component(fun, assigns) |> TestDOM.parse()
  end

  @root ~s([data-element="input"])
  @control ~s([data-part="control"])

  test "renders a text input with label and control" do
    document =
      render(&TestComponent.text_input/1, %{
        id: "user_email",
        name: "user[email]",
        label: "Email",
        value: "a@b.test",
        type: "text",
        errors: [],
        description: nil,
        help: nil
      })

    assert TestDOM.count(document, @root) == 1
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.attr(document, @root, "data-type") == "text"

    assert TestDOM.attr(document, ~s([data-part="label"]), "for") == "user_email"
    assert TestDOM.text(document, ~s([data-part="label"])) =~ "Email"

    assert TestDOM.attr(document, @control, "type") == "text"
    assert TestDOM.attr(document, @control, "id") == "user_email"
    assert TestDOM.attr(document, @control, "name") == "user[email]"
    assert TestDOM.attr(document, @control, "value") == "a@b.test"
  end

  test "links description and help from the control via aria-describedby" do
    document =
      render(&TestComponent.text_input/1, %{
        id: "email",
        name: "email",
        label: "Email",
        description: "We use this for receipts.",
        help: "We never share it.",
        value: nil,
        type: "text",
        errors: []
      })

    assert TestDOM.attr(document, ~s([data-part="description"]), "id") == "email-description"
    assert TestDOM.attr(document, ~s([data-part="help"]), "id") == "email-help"

    describedby = TestDOM.attr(document, @control, "aria-describedby")
    assert describedby =~ "email-description"
    assert describedby =~ "email-help"
  end

  test "renders errors and marks the control invalid" do
    document =
      render(&TestComponent.text_input/1, %{
        id: "email",
        name: "email",
        label: "Email",
        value: nil,
        type: "text",
        errors: ["is invalid"],
        description: nil,
        help: nil
      })

    assert TestDOM.attr(document, @root, "data-invalid") == ""
    assert TestDOM.attr(document, @control, "aria-invalid") == "true"
    assert TestDOM.count(document, ~s([data-part="error"])) == 1
    assert TestDOM.text(document, ~s([data-part="error"])) =~ "is invalid"

    describedby = TestDOM.attr(document, @control, "aria-describedby")
    assert describedby =~ "email-error-1"
  end

  test "renders inner prefix and suffix slots around the control" do
    document = render(&TestComponent.with_slots/1)

    assert TestDOM.count(document, ~s([data-part="inner_prefix"])) == 1
    assert TestDOM.count(document, ~s([data-part="inner_suffix"])) == 1
    assert TestDOM.text(document, ~s([data-part="inner_prefix"])) =~ "@"
    assert TestDOM.text(document, ~s([data-part="inner_suffix"])) =~ ".com"
  end

  test "renders a select with options, prompt, and selected value" do
    document = render(&TestComponent.select_input/1)

    control = TestDOM.query(document, @control)
    assert LazyHTML.tag(control) == ["select"]
    assert TestDOM.attr(document, @control, "name") == "role"

    assert TestDOM.count(document, "option") == 3
    assert TestDOM.text(document, ~s(option[value=""])) == "Select a role"

    selected = TestDOM.query(document, ~s(option[value="user"]))
    assert LazyHTML.attribute(selected, "selected") == [""]
  end

  test "renders a checkbox with a hidden false input" do
    document = render(&TestComponent.checkbox_input/1)

    hidden = TestDOM.query(document, ~s(input[type="hidden"]))
    assert LazyHTML.attribute(hidden, "name") == ["remember_me"]
    assert LazyHTML.attribute(hidden, "value") == ["false"]

    assert TestDOM.attr(document, @control, "type") == "checkbox"
    assert TestDOM.attr(document, @control, "name") == "remember_me"
    assert TestDOM.attr(document, @control, "checked") == ""
  end
end
