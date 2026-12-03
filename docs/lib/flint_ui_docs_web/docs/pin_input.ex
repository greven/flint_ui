defmodule FlintUIDocsWeb.Docs.PinInput do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :pin_input

  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Docs.Snippet

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{
        tab: :styled,
        section: :usage,
        id: :basic,
        title: "Usage",
        controls: [
          %{key: :size, type: :select, default: "md", label: "Size"},
          %{key: :radius, type: :select, default: "md", label: "Radius"},
          %{key: :color, type: :select, default: "primary", label: "Color"}
        ]
      },
      %{tab: :styled, section: :usage, id: :length, title: "Length"},
      %{tab: :styled, section: :usage, id: :type, title: "Accepted Characters"},
      %{tab: :styled, section: :usage, id: :mask, title: "Mask"},
      %{tab: :styled, section: :usage, id: :one_time_code, title: "One-Time Codes"},
      %{tab: :styled, section: :usage, id: :validation, title: "Description and Validation"},
      %{tab: :styled, section: :usage, id: :states, title: "Disabled, Read-only, and Required"},
      %{tab: :styled, section: :usage, id: :field, title: "Form Fields"},
      %{
        tab: :styled,
        section: :examples,
        id: :completion,
        title: "Completion Event",
        group_title: "Examples"
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content="A pin input collects a short code in a row of one-character cells. It renders one
      native text input per character and a hidden input with the joined value, so a form receives
      a single string. The hook filters characters, moves focus, fills from paste, and keeps the
      hidden value in step." />

    <.prose content={~S|`size` grows the cells and their text together. `radius` follows the shared
      radius scale, and `color` tints a filled cell's border and the focus ring. Each cell opts into
      the same field primitive as the text inputs, so the invalid, disabled, and read-only
      treatments match the rest of the form.|} />

    <.preview :let={props} {assigns} code={&code_basic/1}>
      <div class="fl-w-full fl-max-w-sm">
        <Components.pin_input
          id="pin-basic-code"
          name="code"
          label="Verification code"
          description="Enter the four-digit code we sent you."
          length={4}
          size={props.size}
          radius={props.radius}
          color={props.color}
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :length} = assigns) do
    ~H"""
    <.prose content={~S|`length` sets the number of cells and defaults to `4`. Use six cells for a
      typical SMS code, or more for a longer backup code. The hidden input submits the joined code,
      so the server still sees one string.|} />

    <.preview {assigns} code={~S|<.pin_input
      id="pin-six"
      name="code"
      label="Six-digit code"
      length={6}
      one_time_code
    />

    <.pin_input
      id="pin-eight"
      name="backup_code"
      label="Backup code"
      length={8}
      type="alphanumeric"
    />|}>
      <div class="fl-grid-cols-1 fl-w-full fl-max-w-sm fl-gap-lg">
        <Components.pin_input
          id="pin-length-six"
          name="code"
          label="Six-digit code"
          length={6}
          one_time_code
        />

        <Components.pin_input
          id="pin-length-eight"
          name="backup_code"
          label="Backup code"
          length={8}
          type="alphanumeric"
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :type} = assigns) do
    ~H"""
    <.prose content={~S|`type` filters the characters a cell accepts. `alphanumeric` is the default;
      `numeric` accepts digits only and opens a numeric mobile keyboard. Use `regex` with `pattern`
      for a custom alphabet, such as the digits `0` through `3`. Characters that do not match are
      dropped, so pasting a formatted code still fills the cells.|} />

    <.preview {assigns} code={~S|<.pin_input
      id="pin-numeric"
      name="code"
      label="Numeric code"
      length={6}
      type="numeric"
      placeholder="0"
    />

    <.pin_input
      id="pin-regex"
      name="code"
      label="Digits 0 to 3"
      length={4}
      type="regex"
      pattern="[0-3]"
    />|}>
      <div class="fl-grid-cols-1 fl-w-full fl-max-w-sm fl-gap-lg">
        <Components.pin_input
          id="pin-type-numeric"
          name="code"
          label="Numeric code"
          length={6}
          type="numeric"
          placeholder="0"
        />

        <Components.pin_input
          id="pin-type-regex"
          name="code"
          label="Digits 0 to 3"
          length={4}
          type="regex"
          pattern="[0-3]"
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :mask} = assigns) do
    ~H"""
    <.prose content={~S|`mask` renders the cells as password inputs, hiding the typed characters.
      The submitted value is unchanged. Prefer it for a PIN the user chooses; leave a verification
      code readable on a private screen.|} />

    <.preview {assigns} code={~S|<.pin_input
      id="pin-masked"
      name="pin"
      label="PIN"
      length={4}
      type="numeric"
      mask
    />
    |}>
      <div class="fl-w-full fl-max-w-sm">
        <Components.pin_input
          id="pin-mask-example"
          name="pin"
          label="PIN"
          length={4}
          type="numeric"
          mask
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :one_time_code} = assigns) do
    ~H"""
    <.prose content={~S|`one_time_code` sets `autocomplete="one-time-code"` on the cells. Mobile
      keyboards and the operating system can offer a code received by SMS, and password managers
      such as 1Password can recognise the field and suggest the saved one-time password. If a
      manager inserts the whole code into one cell, the hook spreads it across the cells. Leave it
      off for a PIN the user picks rather than receives.|} />

    <.preview {assigns} code={~S|<.pin_input
      id="pin-otp"
      name="code"
      label="One-time code"
      length={6}
      type="numeric"
      one_time_code
      description="We texted a six-digit code to your phone."
    />|}>
      <div class="fl-w-full fl-max-w-sm">
        <Components.pin_input
          id="pin-one-time-code"
          name="code"
          label="One-time code"
          length={6}
          type="numeric"
          one_time_code
          description="We texted a six-digit code to your phone."
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :validation} = assigns) do
    ~H"""
    <.prose content="`description` renders explanatory text below the cells and links it with
      `aria-describedby`. `errors` renders one message per entry, marks the group invalid, and
      marks every cell `aria-invalid`. A `field` carries its own errors once the field has been
      used." />

    <.preview {assigns} code={~S|<.pin_input
      id="pin-invalid"
      name="code"
      label="Verification code"
      length={6}
      errors={["is invalid"]}
      description="Check the code and try again."
    />|}>
      <div class="fl-w-full fl-max-w-sm">
        <Components.pin_input
          id="pin-validation-example"
          name="code"
          label="Verification code"
          length={6}
          errors={["is invalid"]}
          description="Check the code and try again."
        />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :states} = assigns) do
    ~H"""
    <.prose content="`disabled` disables every cell and keeps the code out of the form payload.
      `readonly` keeps the code selectable and submittable but stops editing. `required` marks the
      group and the first cell; the hook extends the native requirement to the whole code until it
      is complete." />

    <.preview
      {assigns}
      code={~S|<.pin_input id="pin-disabled" name="code" label="Disabled" disabled />
    <.pin_input id="pin-readonly" name="code" label="Read-only" value="1234" readonly />
    <.pin_input id="pin-required" name="code" label="Required" required />|}
    >
      <div class="fl-grid-cols-1 fl-w-full fl-max-w-sm fl-gap-lg">
        <Components.pin_input id="pin-disabled-example" name="code" label="Disabled" disabled />
        <Components.pin_input
          id="pin-readonly-example"
          name="code"
          label="Read-only"
          value="1234"
          length={4}
          readonly
        />
        <Components.pin_input id="pin-required-example" name="code" label="Required" required />
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :field} = assigns) do
    ~H"""
    <.prose content="Pass a `Phoenix.HTML.FormField` to derive `id`, `name`, the current value,
      and errors. Errors only render after the field has been used." />

    <.preview {assigns} code={~S|<.form :let={f} for={%{}} as={:user} id="verify-form">
      <.pin_input field={f[:code]} label="Verification code" length={6} one_time_code />
    </.form>|}>
      <.form :let={f} for={%{}} as={:user} id="pin-field-form">
        <div class="fl-w-full fl-max-w-sm">
          <Components.pin_input
            field={f[:code]}
            label="Verification code"
            length={6}
            one_time_code
          />
        </div>
      </.form>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :completion} = assigns) do
    ~H"""
    <.prose content={~S|When every cell is filled, the root gets `data-complete` and the hook
      dispatches `fl:pin_input:complete` with the joined value in `event.detail.value`. Listen for
      it to submit a form or advance to the next step. The event fires when the code becomes
      complete, not on every edit inside an already complete code.|} />

    <.preview
      {assigns}
      preview_id={"#{@preview_id}-event"}
      code={completion_code()}
      code_lang={:javascript}
      code_only
    />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="fl-grid-cols-1 fl-w-full fl-max-w-sm fl-gap-lg">
      <Components.pin_input
        id={"#{@parts_id}-otp"}
        name={"#{@parts_id}-otp"}
        label="Verification code"
        description="Enter the code from your authenticator app."
        length={6}
        value="123"
      />

      <Components.pin_input
        id={"#{@parts_id}-invalid"}
        name={"#{@parts_id}-invalid"}
        label="Invalid code"
        length={4}
        type="numeric"
        value="1234"
        errors={["is invalid"]}
      />
    </div>
    """
  end

  defp code_basic(props) do
    Snippet.component(".pin_input", [
      ~s(id="pin-basic-code"),
      ~s(name="code"),
      ~s(label="Verification code"),
      ~s(description="Enter the four-digit code we sent you."),
      ~s(length={4}),
      Snippet.attr("size", props.size, "md"),
      Snippet.attr("radius", props.radius, "md"),
      Snippet.attr("color", props.color, "primary")
    ])
  end

  defp completion_code do
    """
    const pin = document.querySelector("#verify-form [data-element='pin_input']");

    pin.addEventListener("fl:pin_input:complete", (event) => {
      console.log(event.detail.value);
      event.currentTarget.closest("form")?.requestSubmit();
    });
    """
  end
end
