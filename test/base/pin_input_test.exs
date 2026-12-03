defmodule FlintUI.Base.PinInputTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def basic(assigns) do
      ~H"""
      <.pin_input
        id={@id}
        name={@name}
        label={@label}
        value={@value}
        length={@length}
        type={@type}
        pattern={@pattern}
        inputmode={@inputmode}
        mask={@mask}
        one_time_code={@one_time_code}
        placeholder={@placeholder}
        description={@description}
        errors={@errors}
        disabled={@disabled}
        readonly={@readonly}
        required={@required}
        required_message={@required_message}
        class={@class}
      />
      """
    end

    def field(assigns) do
      ~H"""
      <.pin_input field={@field} label="Verification code" length={6} />
      """
    end

    def field_used(assigns) do
      ~H"""
      <.pin_input field={@field} label="Verification code" length={6} />
      """
    end

    def autofocus(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" autofocus />
      """
    end

    def form(assigns) do
      ~H"""
      <.pin_input id="otp" name="code" label="Code" form="verify-form" />
      """
    end
  end

  @defaults %{
    id: "otp",
    name: "code",
    label: "Verification code",
    value: nil,
    length: 4,
    type: "alphanumeric",
    pattern: nil,
    inputmode: nil,
    mask: false,
    one_time_code: false,
    placeholder: nil,
    description: nil,
    errors: [],
    disabled: false,
    readonly: false,
    required: false,
    required_message: "Please complete the code.",
    class: nil
  }

  defp render(overrides \\ %{}) do
    assigns = Map.merge(@defaults, Map.new(overrides))
    render_component(&TestComponent.basic/1, assigns) |> LazyHTML.from_fragment()
  end

  defp root(html), do: LazyHTML.query(html, ~s([data-part="root"]))
  defp root_attr(html, name), do: LazyHTML.attribute(root(html), name)
  defp inputs(html), do: LazyHTML.query(html, ~s([data-part="input"]))
  defp input_values(html), do: LazyHTML.attribute(inputs(html), "value")
  defp input_attr(html, name), do: LazyHTML.attribute(inputs(html), name)
  defp hidden(html), do: LazyHTML.query(html, ~s([data-part="hidden_input"]))
  defp hidden_attr(html, name), do: LazyHTML.attribute(hidden(html), name)
  defp label(html), do: LazyHTML.query(html, ~s([data-part="label"]))
  defp part(html, name), do: LazyHTML.query(html, ~s([data-part="#{name}"]))

  describe "default render" do
    test "renders a named group with one text input per cell" do
      html = render()

      assert root_attr(html, "data-element") == ["pin_input"]
      assert root_attr(html, "role") == ["group"]
      assert root_attr(html, "phx-hook") == ["FlintUI.PinInput"]
      assert root_attr(html, "data-type") == ["alphanumeric"]
      assert root_attr(html, "data-length") == ["4"]
      assert root_attr(html, "data-mask") == []
      assert root_attr(html, "data-complete") == []
      assert root_attr(html, "data-invalid") == []
      assert root_attr(html, "data-disabled") == []
      assert root_attr(html, "data-readonly") == []
      assert root_attr(html, "data-required") == []
      assert root_attr(html, "aria-describedby") == []

      assert LazyHTML.attribute(label(html), "id") == ["otp-label"]
      assert LazyHTML.text(label(html)) |> String.trim() == "Verification code"
      assert root_attr(html, "aria-labelledby") == ["otp-label"]

      assert Enum.count(inputs(html)) == 4
      assert input_attr(html, "type") == ["text", "text", "text", "text"]
      assert input_attr(html, "inputmode") == ["text", "text", "text", "text"]
      assert input_attr(html, "autocomplete") == ["off", "off", "off", "off"]
      assert input_attr(html, "maxlength") == []

      assert input_attr(html, "id") == ["otp-1", "otp-2", "otp-3", "otp-4"]

      assert input_attr(html, "aria-label") == [
               "Character 1 of 4",
               "Character 2 of 4",
               "Character 3 of 4",
               "Character 4 of 4"
             ]

      assert input_attr(html, "name") == []
      assert input_attr(html, "aria-describedby") == []
      assert input_values(html) == ["", "", "", ""]
      assert input_attr(html, "data-filled") == []
    end

    test "renders one hidden input with the joined code" do
      html = render(value: "12")

      assert Enum.count(hidden(html)) == 1
      assert hidden_attr(html, "type") == ["hidden"]
      assert hidden_attr(html, "name") == ["code"]
      assert hidden_attr(html, "value") == ["12"]
    end
  end

  describe "value" do
    test "splits the value across the cells from the start" do
      html = render(value: "12")

      assert input_values(html) == ["1", "2", "", ""]
      assert input_attr(html, "data-filled") == ["", ""]
      assert root_attr(html, "data-complete") == []
    end

    test "truncates a value longer than the cells" do
      html = render(value: "123456")

      assert input_values(html) == ["1", "2", "3", "4"]
      assert hidden_attr(html, "value") == ["1234"]
    end

    test "filters characters the type does not allow" do
      assert render(value: "1a-2", type: "numeric") |> input_values() == ["1", "2", "", ""]

      assert render(value: "ab12!", type: "alphanumeric") |> input_values() == [
               "a",
               "b",
               "1",
               "2"
             ]
    end

    test "marks a full code complete" do
      html = render(value: "1234")

      assert input_values(html) == ["1", "2", "3", "4"]
      assert root_attr(html, "data-complete") == [""]
    end

    test "trims trailing cells when the value is shorter than the length" do
      html = render(value: "1", length: 6)

      assert input_values(html) == ["1", "", "", "", "", ""]
    end
  end

  describe "type and keyboard" do
    test "numeric uses digit labels and a numeric keyboard" do
      html = render(type: "numeric")

      assert input_attr(html, "inputmode") == ["numeric", "numeric", "numeric", "numeric"]

      assert input_attr(html, "aria-label") == [
               "Digit 1 of 4",
               "Digit 2 of 4",
               "Digit 3 of 4",
               "Digit 4 of 4"
             ]
    end

    test "regex filters characters with the pattern" do
      html = render(type: "regex", pattern: "[0-3]", value: "1234")

      assert input_values(html) == ["1", "2", "3", ""]
    end

    test "regex requires a pattern" do
      assert_raise ArgumentError, ~r/expected pattern to be set/, fn ->
        render(type: "regex")
      end
    end

    test "inputmode overrides the inferred keyboard" do
      html = render(type: "numeric", inputmode: "tel")

      assert input_attr(html, "inputmode") == ["tel", "tel", "tel", "tel"]
    end
  end

  describe "mask and one-time code" do
    test "mask renders password inputs" do
      html = render(mask: true)

      assert root_attr(html, "data-mask") == [""]
      assert input_attr(html, "type") == ["password", "password", "password", "password"]
    end

    test "one_time_code advertises the autofill hint" do
      html = render(one_time_code: true)

      assert input_attr(html, "autocomplete") == [
               "one-time-code",
               "one-time-code",
               "one-time-code",
               "one-time-code"
             ]
    end
  end

  describe "description and errors" do
    test "links the description and every error to the group and cells" do
      html = render(description: "Check your messages.", errors: ["is invalid", "is expired"])

      assert root_attr(html, "data-invalid") == [""]
      assert root_attr(html, "aria-invalid") == ["true"]

      assert root_attr(html, "aria-describedby") == [
               "otp-description otp-error-1 otp-error-2"
             ]

      assert input_attr(html, "aria-describedby") == [
               "otp-description otp-error-1 otp-error-2",
               "otp-description otp-error-1 otp-error-2",
               "otp-description otp-error-1 otp-error-2",
               "otp-description otp-error-1 otp-error-2"
             ]

      assert input_attr(html, "aria-invalid") == ["true", "true", "true", "true"]

      assert LazyHTML.attribute(part(html, "description"), "id") == ["otp-description"]
      assert LazyHTML.text(part(html, "description")) |> String.trim() == "Check your messages."

      errors = part(html, "error")
      assert Enum.count(errors) == 2
      assert LazyHTML.text(LazyHTML.query(html, "#otp-error-1")) |> String.trim() == "is invalid"
      assert Enum.count(LazyHTML.query(errors, ~s([data-part="error_icon"]))) == 2
    end

    test "interpolates raw error tuples" do
      html = render(errors: [{"must be %{count} characters", [count: 6]}])

      assert LazyHTML.text(LazyHTML.query(html, "#otp-error-1")) |> String.trim() ==
               "must be 6 characters"
    end
  end

  describe "states and forwarding" do
    test "renders disabled, read-only, and required state" do
      html = render(disabled: true, readonly: true, required: true)

      assert root_attr(html, "data-disabled") == [""]
      assert root_attr(html, "data-readonly") == [""]
      assert root_attr(html, "data-required") == [""]
      assert root_attr(html, "aria-required") == ["true"]

      assert root_attr(html, "data-required-message") == ["Please complete the code."]

      assert input_attr(html, "disabled") == ["", "", "", ""]
      assert input_attr(html, "readonly") == ["", "", "", ""]
      assert input_attr(html, "required") == [""]
      assert input_attr(html, "aria-required") == ["true", "true", "true", "true"]

      assert hidden_attr(html, "disabled") == [""]
      assert hidden_attr(html, "readonly") == []
    end

    test "autofocus moves to the first cell" do
      html =
        render_component(&TestComponent.autofocus/1, %{}) |> LazyHTML.from_fragment()

      assert Enum.map(inputs(html), &LazyHTML.attribute(&1, "autofocus")) == [
               [""],
               [],
               [],
               []
             ]
    end

    test "form is forwarded to every cell and the hidden input" do
      html = render_component(&TestComponent.form/1, %{}) |> LazyHTML.from_fragment()

      assert input_attr(html, "form") == [
               "verify-form",
               "verify-form",
               "verify-form",
               "verify-form"
             ]

      assert hidden_attr(html, "form") == ["verify-form"]
    end

    test "puts the caller class on the group root" do
      html = render(class: "code-entry")

      assert root_attr(html, "class") == ["code-entry"]
    end
  end

  describe "form fields" do
    test "derives the id, name, and value from a field" do
      form = Phoenix.Component.to_form(%{"code" => "123"}, as: :user)

      html =
        render_component(&TestComponent.field/1, %{field: form[:code]})
        |> LazyHTML.from_fragment()

      assert root_attr(html, "id") == ["user_code"]
      assert hidden_attr(html, "name") == ["user[code]"]
      assert hidden_attr(html, "value") == ["123"]

      assert Enum.count(inputs(html)) == 6
      assert input_values(html) == ["1", "2", "3", "", "", ""]

      assert input_attr(html, "id") == [
               "user_code-1",
               "user_code-2",
               "user_code-3",
               "user_code-4",
               "user_code-5",
               "user_code-6"
             ]
    end

    test "hides unused errors and shows used ones" do
      unused =
        Phoenix.Component.to_form(%{},
          as: :user,
          errors: [code: {"is invalid", [validation: :format]}]
        )

      html =
        render_component(&TestComponent.field/1, %{field: unused[:code]})
        |> LazyHTML.from_fragment()

      assert root_attr(html, "data-invalid") == []
      assert Enum.empty?(part(html, "error"))

      used =
        Phoenix.Component.to_form(%{"code" => "12"},
          as: :user,
          errors: [code: {"is invalid", [validation: :format]}]
        )

      html =
        render_component(&TestComponent.field_used/1, %{field: used[:code]})
        |> LazyHTML.from_fragment()

      assert root_attr(html, "data-invalid") == [""]
      assert input_attr(html, "aria-invalid") == ["true", "true", "true", "true", "true", "true"]

      assert LazyHTML.text(LazyHTML.query(html, "#user_code-error-1")) |> String.trim() ==
               "is invalid"
    end
  end

  describe "metadata" do
    test "declares a documented contract" do
      assert %FlintUI.Meta{name: :pin_input, type: :form} = FlintUI.Base.PinInput.meta()

      parts = FlintUI.Base.PinInput.parts_attrs()
      assert parts |> hd() |> elem(0) == :root

      assert Enum.map(parts, &elem(&1, 0)) == [
               :root,
               :label,
               :label_text,
               :group,
               :input,
               :hidden_input,
               :description,
               :error,
               :error_icon
             ]

      assert Enum.any?(parts[:input], &(&1.name == "aria-describedby"))
      assert Enum.any?(parts[:input], &(&1.name == "[data-filled]"))
      assert Enum.any?(parts[:hidden_input], &(&1.name == "name"))
      assert Enum.any?(parts[:root], &(&1.name == "role"))
    end

    test "documents events, keyboard interactions, and states" do
      assert Enum.any?(
               FlintUI.Base.PinInput.events(),
               &(&1.name == "fl:pin_input:complete")
             )

      assert Enum.any?(FlintUI.Base.PinInput.keyboard(), &(&1.keys == "Backspace"))

      assert Enum.any?(
               FlintUI.Base.PinInput.states(),
               &(&1.name == "complete" and &1.selector =~ "data-complete")
             )
    end
  end
end
