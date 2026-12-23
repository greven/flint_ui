defmodule FlintUI.Base.InputTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def default(assigns) do
      ~H"""
      <.input id="email" name="email" label="Email" />
      """
    end

    def with_value(assigns) do
      ~H"""
      <.input id="email" name="email" label="Email" value="a@b.test" />
      """
    end

    def invalid(assigns) do
      ~H"""
      <.input id="email" name="email" label="Email" errors={["is invalid"]} />
      """
    end

    def described(assigns) do
      ~H"""
      <.input
        id="email"
        name="email"
        label="Email"
        description="Used for receipts."
        help="Never shared."
      />
      """
    end

    def label_extras(assigns) do
      ~H"""
      <.input id="email" name="email" label="Email" sublabel="Required" hint="Work address" />
      """
    end

    def disabled(assigns) do
      ~H"""
      <.input id="email" name="email" label="Email" disabled />
      """
    end

    def readonly(assigns) do
      ~H"""
      <.input id="email" name="email" label="Email" readonly />
      """
    end

    def clearable(assigns) do
      ~H"""
      <.input id="search" name="search" label="Search" value="abc" clearable />
      """
    end

    def clearable_empty(assigns) do
      ~H"""
      <.input id="search" name="search" label="Search" clearable />
      """
    end

    def clearable_disabled(assigns) do
      ~H"""
      <.input id="search" name="search" label="Search" value="abc" clearable disabled />
      """
    end

    def select(assigns) do
      ~H"""
      <.input
        id="role"
        name="role"
        label="Role"
        type="select"
        options={[Admin: "admin", User: "user"]}
      />
      """
    end

    def select_multiple(assigns) do
      ~H"""
      <.input
        id="roles"
        name="roles"
        label="Roles"
        type="select"
        multiple
        options={[Admin: "admin", User: "user"]}
      />
      """
    end

    def textarea(assigns) do
      ~H"""
      <.input id="bio" name="bio" label="Bio" type="textarea" />
      """
    end

    def checkbox(assigns) do
      ~H"""
      <.input id="remember" name="remember" label="Remember" type="checkbox" value="true" />
      """
    end

    def hidden(assigns) do
      ~H"""
      <.input id="token" name="token" type="hidden" value="secret" />
      """
    end

    def outer_slots(assigns) do
      ~H"""
      <.input name="domain" label="Domain">
        <:outer_prefix>https://</:outer_prefix>
        <:outer_suffix>.example.com</:outer_suffix>
      </.input>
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

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.with_value/1, ["value"]},
      {&TestComponent.invalid/1, []},
      {&TestComponent.described/1, []},
      {&TestComponent.label_extras/1, []},
      {&TestComponent.disabled/1, ["disabled"]},
      {&TestComponent.readonly/1, ["readonly"]},
      {&TestComponent.clearable/1, ["value"]},
      {&TestComponent.clearable_empty/1, []},
      {&TestComponent.clearable_disabled/1, ["disabled", "value"]},
      {&TestComponent.select/1, []},
      {&TestComponent.select_multiple/1, ["multiple"]},
      {&TestComponent.textarea/1, []},
      {&TestComponent.checkbox/1, ["value", "checked"]},
      {&TestComponent.hidden/1, ["type", "name", "value"]},
      {&TestComponent.outer_slots/1, []},
      {&TestComponent.with_slots/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Input, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    input = FlintUI.Base.Input

    default = render(&TestComponent.default/1)

    for name <- ~w(invalid disabled readonly) do
      PartsContract.assert_state(input, default, name, false)
    end

    invalid = render(&TestComponent.invalid/1)
    PartsContract.assert_state(input, invalid, "invalid")
    PartsContract.assert_state(input, invalid, "disabled", false)
    PartsContract.assert_state(input, invalid, "readonly", false)

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(input, disabled, "disabled")
    PartsContract.assert_state(input, disabled, "invalid", false)
    PartsContract.assert_state(input, disabled, "readonly", false)

    readonly = render(&TestComponent.readonly/1)
    PartsContract.assert_state(input, readonly, "readonly")
    PartsContract.assert_state(input, readonly, "disabled", false)
    PartsContract.assert_state(input, readonly, "invalid", false)

    clearable_disabled = render(&TestComponent.clearable_disabled/1)
    PartsContract.assert_state(input, clearable_disabled, "disabled")
  end
end
