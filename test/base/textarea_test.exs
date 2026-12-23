defmodule FlintUI.Base.TextareaTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.textarea id="bio" name="bio" label="Bio" value="I write accessible interfaces." />
      """
    end

    def labelled(assigns) do
      ~H"""
      <.textarea
        id="bio"
        name="bio"
        label="Bio"
        sublabel="Optional"
        hint="Shown on your profile"
        description="A short introduction."
        help="Markdown is supported."
        rows="4"
        placeholder="Tell us about yourself"
      />
      """
    end

    def described(assigns) do
      ~H"""
      <.textarea id="bio" name="bio" label="Bio" errors={["is required"]} />
      """
    end

    def states(assigns) do
      ~H"""
      <.textarea id="bio" name="bio" label="Bio" disabled readonly required />
      """
    end

    def with_value(assigns) do
      ~H"""
      <.textarea id="bio" name="bio" label="Bio" value="I write accessible interfaces." />
      """
    end

    def invalid(assigns) do
      ~H"""
      <.textarea id="bio" name="bio" label="Bio" errors={["is required"]} />
      """
    end

    def disabled(assigns) do
      ~H"""
      <.textarea id="bio" name="bio" label="Bio" disabled />
      """
    end

    def readonly(assigns) do
      ~H"""
      <.textarea id="bio" name="bio" label="Bio" readonly />
      """
    end

    def required(assigns) do
      ~H"""
      <.textarea id="bio" name="bio" label="Bio" required />
      """
    end

    def rest_attrs(assigns) do
      ~H"""
      <.textarea
        id="bio"
        name="bio"
        label="Bio"
        class="w-full"
        rows="4"
        placeholder="Tell us about yourself"
        maxlength="500"
      />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="textarea"])
  @control ~s([data-part="control"])

  test "renders the root, the label, and the native textarea with its value" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @root) == 1
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.attr(document, @root, "data-disabled") == nil
    assert TestDOM.attr(document, @root, "data-invalid") == nil
    assert TestDOM.attr(document, @root, "data-readonly") == nil
    assert TestDOM.attr(document, @root, "data-required") == nil

    assert TestDOM.attr(document, ~s([data-part="label"]), "for") == "bio"
    assert TestDOM.text(document, ~s([data-part="label_text"])) == "Bio"

    control = TestDOM.query(document, @control)
    assert LazyHTML.tag(control) == ["textarea"]
    assert TestDOM.attr(document, @control, "id") == "bio"
    assert TestDOM.attr(document, @control, "name") == "bio"
    assert TestDOM.text(document, @control) == "I write accessible interfaces."
  end

  test "renders sublabel, hint, description, and help parts and passes rest through" do
    document = render(&TestComponent.labelled/1)

    assert TestDOM.text(document, ~s([data-part="sublabel"])) == "Optional"
    assert TestDOM.text(document, ~s([data-part="hint"])) == "Shown on your profile"
    assert TestDOM.text(document, ~s([data-part="description"])) == "A short introduction."
    assert TestDOM.text(document, ~s([data-part="help"])) == "Markdown is supported."

    # Native attributes pass through rest to the control.
    assert TestDOM.attr(document, @control, "rows") == "4"
    assert TestDOM.attr(document, @control, "placeholder") == "Tell us about yourself"

    # Description and help are linked from the control.
    assert TestDOM.attr(document, @control, "aria-describedby") == "bio-description bio-help"
  end

  test "errors set aria-invalid and are linked with aria-describedby" do
    document = render(&TestComponent.described/1)

    assert TestDOM.attr(document, @root, "data-invalid") == ""
    assert TestDOM.attr(document, @control, "aria-invalid") == "true"
    assert TestDOM.attr(document, @control, "aria-describedby") == "bio-error-1"

    assert TestDOM.count(document, ~s([data-part="error"])) == 1
    assert TestDOM.attr(document, ~s([data-part="error"]), "id") == "bio-error-1"
    assert TestDOM.text(document, ~s([data-part="error"])) =~ "is required"
    assert TestDOM.attr(document, ~s([data-part="error_icon"]), "aria-hidden") == "true"
  end

  test "disabled, readonly, and required map to data hooks and native attributes" do
    document = render(&TestComponent.states/1)

    assert TestDOM.attr(document, @root, "data-disabled") == ""
    assert TestDOM.attr(document, @root, "data-readonly") == ""
    assert TestDOM.attr(document, @root, "data-required") == ""

    assert TestDOM.attr(document, @control, "disabled") == ""
    assert TestDOM.attr(document, @control, "readonly") == ""
    assert TestDOM.attr(document, @control, "required") == ""
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.with_value/1, []},
      # Native control attributes that mirror public props or pass through rest.
      {&TestComponent.labelled/1, ["rows", "placeholder"]},
      {&TestComponent.described/1, []},
      {&TestComponent.invalid/1, []},
      {&TestComponent.states/1, ["disabled", "readonly", "required"]},
      {&TestComponent.disabled/1, ["disabled"]},
      {&TestComponent.readonly/1, ["readonly"]},
      {&TestComponent.required/1, ["required"]},
      {&TestComponent.rest_attrs/1, ["class", "rows", "placeholder", "maxlength"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Textarea, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    textarea = FlintUI.Base.Textarea

    default = render(&TestComponent.default/1)

    for name <- ~w(invalid disabled readonly required) do
      PartsContract.assert_state(textarea, default, name, false)
    end

    invalid = render(&TestComponent.invalid/1)
    PartsContract.assert_state(textarea, invalid, "invalid")
    PartsContract.assert_state(textarea, invalid, "disabled", false)
    PartsContract.assert_state(textarea, invalid, "readonly", false)
    PartsContract.assert_state(textarea, invalid, "required", false)

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(textarea, disabled, "disabled")
    PartsContract.assert_state(textarea, disabled, "invalid", false)
    PartsContract.assert_state(textarea, disabled, "readonly", false)
    PartsContract.assert_state(textarea, disabled, "required", false)

    readonly = render(&TestComponent.readonly/1)
    PartsContract.assert_state(textarea, readonly, "readonly")
    PartsContract.assert_state(textarea, readonly, "invalid", false)
    PartsContract.assert_state(textarea, readonly, "disabled", false)
    PartsContract.assert_state(textarea, readonly, "required", false)

    required = render(&TestComponent.required/1)
    PartsContract.assert_state(textarea, required, "required")
    PartsContract.assert_state(textarea, required, "invalid", false)
    PartsContract.assert_state(textarea, required, "disabled", false)
    PartsContract.assert_state(textarea, required, "readonly", false)

    states = render(&TestComponent.states/1)
    PartsContract.assert_state(textarea, states, "disabled")
    PartsContract.assert_state(textarea, states, "readonly")
    PartsContract.assert_state(textarea, states, "required")
    PartsContract.assert_state(textarea, states, "invalid", false)
  end
end
