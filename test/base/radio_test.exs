defmodule FlintUI.Base.RadioTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" />
      """
    end

    def checked(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" checked />
      """
    end

    def states(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" disabled required />
      """
    end

    def described(assigns) do
      ~H"""
      <.radio
        id="plan-pro"
        name="plan"
        value="pro"
        label="Pro"
        sublabel="Recommended"
        description="Choose carefully."
        errors={["pick a plan"]}
      />
      """
    end

    def inner_block(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Ignored">
        <strong data-test="custom-label">Pro plan</strong>
      </.radio>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" disabled />
      """
    end

    def required(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" required />
      """
    end

    def with_errors(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" errors={["pick a plan"]} />
      """
    end

    def with_description(assigns) do
      ~H"""
      <.radio
        id="plan-pro"
        name="plan"
        value="pro"
        label="Pro"
        description="Choose carefully."
      />
      """
    end

    def with_sublabel(assigns) do
      ~H"""
      <.radio id="plan-pro" name="plan" value="pro" label="Pro" sublabel="Recommended" />
      """
    end

    def field(assigns) do
      form = to_form(%{"plan" => "pro"}, as: :user)
      assigns = assign(assigns, :field, form[:plan])

      ~H"""
      <.radio field={@field} value="pro" label="Pro" />
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.radio
        id="plan-pro"
        name="plan"
        value="pro"
        label="Pro"
        tabindex="0"
        aria-label="Pro plan"
      />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="radio"])
  @control ~s([data-part="control"])

  test "renders the root, label, indicator, and native control" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @root) == 1
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.attr(document, @root, "data-disabled") == nil
    assert TestDOM.attr(document, @root, "data-invalid") == nil
    assert TestDOM.attr(document, @root, "data-required") == nil

    # The label wraps the native input and points at it with for.
    assert TestDOM.attr(document, ~s([data-part="label"]), "for") == "plan-pro"
    assert TestDOM.count(document, ~s([data-part="label"] #{@control})) == 1

    # The indicator wraps the focusable native input, so it must not hide
    # from assistive technology with aria-hidden.
    assert TestDOM.attr(document, ~s([data-part="indicator"]), "aria-hidden") == nil

    assert TestDOM.attr(document, @control, "type") == "radio"
    assert TestDOM.attr(document, @control, "id") == "plan-pro"
    assert TestDOM.attr(document, @control, "name") == "plan"
    assert TestDOM.attr(document, @control, "value") == "pro"
    assert TestDOM.attr(document, @control, "checked") == nil
    assert TestDOM.text(document, ~s([data-part="label_text"])) == "Pro"
  end

  test "checked sets the selected state on the native control" do
    document = render(&TestComponent.checked/1)

    assert TestDOM.attr(document, @control, "checked") == ""
  end

  test "disabled and required map to data hooks and native attributes" do
    document = render(&TestComponent.states/1)

    assert TestDOM.attr(document, @root, "data-disabled") == ""
    assert TestDOM.attr(document, @root, "data-required") == ""
    assert TestDOM.attr(document, @control, "disabled") == ""
    assert TestDOM.attr(document, @control, "required") == ""
  end

  test "description and errors are linked with aria-describedby" do
    document = render(&TestComponent.described/1)

    assert TestDOM.attr(document, @root, "data-invalid") == ""
    assert TestDOM.attr(document, @control, "aria-invalid") == "true"

    assert TestDOM.attr(document, @control, "aria-describedby") ==
             "plan-pro-description plan-pro-error-1"

    assert TestDOM.text(document, ~s([data-part="description"])) == "Choose carefully."
    assert TestDOM.attr(document, ~s([data-part="description"]), "id") == "plan-pro-description"
    assert TestDOM.text(document, ~s([data-part="sublabel"])) == "Recommended"

    assert TestDOM.count(document, ~s([data-part="error"])) == 1
    assert TestDOM.attr(document, ~s([data-part="error"]), "id") == "plan-pro-error-1"
    assert TestDOM.text(document, ~s([data-part="error"])) =~ "pick a plan"
    assert TestDOM.attr(document, ~s([data-part="error_icon"]), "aria-hidden") == "true"
  end

  test "the inner block replaces the label content" do
    document = render(&TestComponent.inner_block/1)

    assert TestDOM.count(document, ~s([data-part="label_text"] [data-test="custom-label"])) == 1
    assert TestDOM.text(document, ~s([data-part="label_text"])) =~ "Pro plan"
  end

  test "every rendered part attribute is declared in the schema" do
    # The root template always renders class={@class} (empty when not passed).
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.checked/1, ["class"]},
      # Native control attributes that mirror the public props.
      {&TestComponent.states/1, ["class", "disabled", "required"]},
      {&TestComponent.described/1, ["class"]},
      {&TestComponent.inner_block/1, ["class"]},
      {&TestComponent.disabled/1, ["class", "disabled"]},
      {&TestComponent.required/1, ["class", "required"]},
      {&TestComponent.with_errors/1, ["class"]},
      {&TestComponent.with_description/1, ["class"]},
      {&TestComponent.with_sublabel/1, ["class"]},
      {&TestComponent.field/1, ["class"]},
      # Caller globals that pass through :rest onto the native control.
      {&TestComponent.with_rest/1, ["class", "tabindex", "aria-label"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Radio, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    radio = FlintUI.Base.Radio

    default = render(&TestComponent.default/1)

    for name <- ~w(disabled invalid required) do
      PartsContract.assert_state(radio, default, name, false)
    end

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(radio, disabled, "disabled")
    PartsContract.assert_state(radio, disabled, "invalid", false)
    PartsContract.assert_state(radio, disabled, "required", false)

    required = render(&TestComponent.required/1)
    PartsContract.assert_state(radio, required, "required")
    PartsContract.assert_state(radio, required, "disabled", false)
    PartsContract.assert_state(radio, required, "invalid", false)

    with_errors = render(&TestComponent.with_errors/1)
    PartsContract.assert_state(radio, with_errors, "invalid")
    PartsContract.assert_state(radio, with_errors, "disabled", false)
    PartsContract.assert_state(radio, with_errors, "required", false)

    states = render(&TestComponent.states/1)
    PartsContract.assert_state(radio, states, "disabled")
    PartsContract.assert_state(radio, states, "required")
    PartsContract.assert_state(radio, states, "invalid", false)

    described = render(&TestComponent.described/1)
    PartsContract.assert_state(radio, described, "invalid")
    PartsContract.assert_state(radio, described, "disabled", false)
    PartsContract.assert_state(radio, described, "required", false)
  end
end
