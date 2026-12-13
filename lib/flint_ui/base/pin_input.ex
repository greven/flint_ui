defmodule FlintUI.Base.PinInput do
  @moduledoc """
  Renders a fixed-length PIN or one-time-password input with one character per
  cell.

  A pin input collects a short code such as a PIN, an SMS verification code, or
  an invite code. It keeps one native text input per character, so the browser
  still owns focus, selection, and mobile keyboards, while a small hook moves
  focus, filters characters, and keeps a single form value in step.

      <.pin_input id="otp" name="code" label="Verification code" length={6} />

  The visible cells have no `name`; a hidden input carries the joined code under
  the component's `name`. The server therefore receives one string, not a list
  of characters: `%{"code" => "123456"}`.

  Pass a `Phoenix.HTML.FormField` to bind the component to a form. `id`, `name`,
  the current value, and the errors are derived from the field, and errors only
  show after the field has been used (`Phoenix.Component.used_input?/1`):

      <.pin_input field={@form[:code]} label="Verification code" length={6} />

  A bound value is split across the cells from the start. Values that are
  longer than `length` are truncated, and values containing a character the
  `type` does not allow are filtered, so the server-rendered cells and the
  hidden input always agree with what the hook would produce. Clearing a cell
  shifts the later characters left, so the code stays compact and the hidden
  value never contains gaps.

  ## Length and type

  `length` is the number of cells and defaults to `4`. `type` decides which
  characters are accepted:

    * `alphanumeric` (the default) accepts ASCII letters and digits.
    * `numeric` accepts digits only and switches the cells to a numeric mobile
      keyboard.
    * `regex` accepts a character that matches `pattern`, a JavaScript-compatible
      regular expression source such as `[0-3]` or `^[a-z]$`.

      <.pin_input field={@form[:code]} name="code" length={4} type="regex" pattern="[0-3]" />

  `inputmode` overrides the mobile keyboard inferred from `type`. Use it when a
  regex code is numeric even though the pattern is not the `numeric` type.

  ## Masking

  `mask` renders the cells as password inputs, so the typed characters are not
  visible. The submitted value is unchanged. Prefer masking for PINs and leave
  verification codes readable when the surrounding screen is private.

  ## One-time codes

  `one_time_code` sets `autocomplete="one-time-code"` on the cells, which lets
  mobile keyboards, the operating system, and password managers such as
  1Password recognise a received code and offer to fill it. When a manager
  inserts the whole code into one cell, the hook spreads it across the cells.
  Leave it off for a PIN the user chooses rather than receives.

  ## Completion

  When every cell is filled, the root gets `data-complete` and the hook
  dispatches `fl:pin_input:complete` on the root with the joined value in
  `event.detail.value`. Listen for it to submit a form or move to the next step:

      <div phx-hook="VerifyCode" id="verify-code">
        <.pin_input id="otp" name="code" length={6} />
      </div>

  The event is dispatched only when the code becomes complete, not on every
  keystroke inside an already complete code. Clearing and refilling a cell fires
  it again.

  ## Validation

  `required` marks the group and the first cell, and the hook gives the first
  cell a custom validity message until the whole code is filled. Without the
  hook the browser can only require the first character, so validate the code
  on the server too. `required_message` sets that browser message.

  `errors` and `description` are linked to the group and to every cell with
  `aria-describedby`, and every cell is marked `aria-invalid` when a message is
  present. Pass translated strings; raw `{message, options}` tuples are
  interpolated like the other FlintUI fields.

  ## Accessibility

  The root is a `role="group"` named by `label`. Each cell has an accessible
  name such as “Digit 1 of 4”, so a screen reader announces both the group and
  the position. When the surrounding markup already provides a name, pass
  `aria-label` or `aria-labelledby` through the global attributes.

  The cells are ordinary text inputs. They keep native focus, selection,
  mobile keyboards, and forced-colors support. The hidden input is not exposed
  to assistive technology. `disabled` disables every cell and the hidden input;
  `readonly` keeps the value selectable and submittable but stops editing.

  The visible code is not a live region. Announce a status change with a
  separate `role="status"` region when completion matters.

  ## Keyboard

  - `Tab` - moves focus into the cells and then out of the group.
  - `Left Arrow` / `Right Arrow` - moves focus between the cells.
  - `Home` / `End` - moves focus to the first or last cell.
  - `Backspace` - clears the focused cell, or moves back and clears the previous
    cell when the focused one is empty.
  - `Delete` - clears the focused cell.
  - Character keys - enter a character, filter it, and move to the next cell.
  - `Enter` - submits the enclosing form.
  - Paste - fills the cells from the focused position with the filtered
    clipboard text.
  """

  use FlintUI.Component

  alias FlintUI.Field

  @types ~w(alphanumeric numeric regex)
  @input_modes ~w(text numeric tel decimal search email url none)
  @default_length 4
  @default_required_message "Please complete the code."

  @impl true
  def meta do
    %Meta{
      name: :pin_input,
      type: :form,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "[data-element]",
          value: "pin_input",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "The group root that owns the label, cells, and messages."
        },
        %Meta.PartAttr{
          name: "[data-type]",
          value: "alphanumeric | numeric | regex",
          description: "The resolved character filter, read by the hook."
        },
        %Meta.PartAttr{
          name: "[data-length]",
          value: "integer",
          description: "The number of cells."
        },
        %Meta.PartAttr{
          name: "[data-pattern]",
          value: "string",
          description:
            "The regex source the hook applies to typed characters, when `type` is `regex`."
        },
        %Meta.PartAttr{
          name: "[data-mask]",
          value: "boolean",
          description: "Present when the cells render as password inputs."
        },
        %Meta.PartAttr{
          name: "[data-disabled]",
          value: "boolean",
          description: "Present when the pin input is disabled."
        },
        %Meta.PartAttr{
          name: "[data-readonly]",
          value: "boolean",
          description: "Present when the pin input is read-only."
        },
        %Meta.PartAttr{
          name: "[data-required]",
          value: "boolean",
          description: "Present when the code must be complete."
        },
        %Meta.PartAttr{
          name: "[data-invalid]",
          value: "boolean",
          description: "Present when the pin input has at least one error."
        },
        %Meta.PartAttr{
          name: "[data-complete]",
          value: "boolean",
          description: "Present when every cell holds a character."
        },
        %Meta.PartAttr{
          name: "[data-required-message]",
          value: "string",
          description:
            "The custom validity message the hook applies to the first cell while a required code is incomplete."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description:
            "The group id, derived from `field` when omitted and generated when neither is given. The cells derive their ids from it."
        },
        %Meta.PartAttr{
          name: "phx-hook",
          value: "FlintUI.PinInput",
          description:
            "The JS hook that filters input, manages focus, fills from paste, and keeps the hidden value in step."
        },
        %Meta.PartAttr{
          name: "role",
          value: ~s("group"),
          description: "Exposes the cells as one named group."
        },
        %Meta.PartAttr{
          name: "aria-labelledby",
          value: "string",
          description: "The label id, combined with a caller-supplied value."
        },
        %Meta.PartAttr{
          name: "aria-describedby",
          value: "string",
          description:
            "The description and error message ids, appended to a caller-supplied value."
        },
        %Meta.PartAttr{
          name: "aria-invalid",
          value: ~s("true"),
          description: "Set when the pin input has errors."
        },
        %Meta.PartAttr{
          name: "aria-required",
          value: ~s("true"),
          description: "Set when the code must be complete."
        }
      ],
      label_group: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "label_group",
          description:
            "Wraps the label and its description so the label stack has its own rhythm."
        }
      ],
      label: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "label",
          description: "The group label wrapper, named by the root with `aria-labelledby`."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The label id, derived from the group id."
        }
      ],
      label_text: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "label_text",
          description: "The label text styled by the field primitive."
        }
      ],
      description: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "description",
          description:
            "Explanatory text shown between the label and the cells and exposed through `aria-describedby`."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The description id, derived from the group id."
        }
      ],
      group: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "group",
          description: "The wrapper that lays out the cells and the hidden input."
        }
      ],
      input: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "input",
          description: "One native text input per character."
        },
        %Meta.PartAttr{
          name: "[data-field-control]",
          value: "boolean",
          description:
            "Opts the cell into the shared field primitive when the styled wrapper adds `data-field` to the root."
        },
        %Meta.PartAttr{
          name: "type",
          value: ~s("text" | "password"),
          description: "The native type. `password` is used when `mask` is set."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "`<group id>-<position>`, starting at 1."
        },
        %Meta.PartAttr{
          name: "inputmode",
          value: "string",
          description:
            "The mobile keyboard, inferred from `type` or set by the `inputmode` attribute."
        },
        %Meta.PartAttr{
          name: "autocomplete",
          value: ~s("one-time-code" | "off"),
          description:
            "`one-time-code` when `one_time_code` is set, otherwise `off` so password managers do not offer a received code for a user-chosen PIN."
        },
        %Meta.PartAttr{
          name: "value",
          value: "string",
          description: "The character in this cell, or an empty string."
        },
        %Meta.PartAttr{
          name: "placeholder",
          value: "string",
          description: "The placeholder character, when set."
        },
        %Meta.PartAttr{
          name: "[data-index]",
          value: "integer",
          description: "The zero-based position of the cell."
        },
        %Meta.PartAttr{
          name: "[data-filled]",
          value: "boolean",
          description: "Present when the cell holds a character."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The position name, such as `Digit 1 of 4`."
        },
        %Meta.PartAttr{
          name: "aria-describedby",
          value: "string",
          description: "The group's description and error message ids."
        },
        %Meta.PartAttr{
          name: "aria-invalid",
          value: ~s("true"),
          description: "Set when the pin input has errors."
        },
        %Meta.PartAttr{
          name: "aria-required",
          value: ~s("true"),
          description: "Set when the code must be complete."
        },
        %Meta.PartAttr{
          name: "required",
          value: "boolean",
          description:
            "Set on the first cell only. The hook extends the requirement to the whole code."
        },
        %Meta.PartAttr{
          name: "disabled",
          value: "boolean",
          description: "Present when the pin input is disabled."
        },
        %Meta.PartAttr{
          name: "readonly",
          value: "boolean",
          description: "Present when the pin input is read-only."
        },
        %Meta.PartAttr{
          name: "autofocus",
          value: "boolean",
          description: "Present on the first cell when the caller sets `autofocus`."
        },
        %Meta.PartAttr{
          name: "form",
          value: "string",
          description: "The associated form id, forwarded from the global attributes."
        }
      ],
      hidden_input: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "hidden_input",
          description: "The hidden input that carries the joined code to the form."
        },
        %Meta.PartAttr{
          name: "type",
          value: ~s("hidden"),
          description: "The native hidden type."
        },
        %Meta.PartAttr{
          name: "name",
          value: "string",
          description: "The form parameter name."
        },
        %Meta.PartAttr{
          name: "value",
          value: "string",
          description: "The joined code."
        },
        %Meta.PartAttr{
          name: "disabled",
          value: "boolean",
          description: "Present when the pin input is disabled."
        },
        %Meta.PartAttr{
          name: "form",
          value: "string",
          description: "The associated form id, forwarded from the global attributes."
        }
      ],
      error: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "error",
          description:
            "One error message. Each message carries its own id and is exposed through `aria-describedby`."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The error id, derived from the group id and the message index."
        }
      ],
      error_icon: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "error_icon",
          description: "The decorative warning icon that precedes each error message."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The icon is decorative; the error text carries the message."
        }
      ]
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "fl:pin_input:complete",
        source: :client,
        doc:
          "Dispatched on the root when the code becomes complete, with the joined value in `event.detail.value`. Bubbles. It fires again after the code becomes incomplete and is filled again, not on every edit inside an already complete code."
      }
    ]
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description: "Moves focus into the cells and then out of the group."
      },
      %Meta.Keyboard{
        keys: "Left Arrow / Right Arrow",
        description: "Moves focus between the cells."
      },
      %Meta.Keyboard{
        keys: "Home / End",
        description: "Moves focus to the first or last cell."
      },
      %Meta.Keyboard{
        keys: "Backspace",
        description:
          "Clears the focused cell, or moves back and clears the previous cell when the focused one is empty."
      },
      %Meta.Keyboard{
        keys: "Delete",
        description: "Clears the focused cell."
      },
      %Meta.Keyboard{
        keys: "Character keys",
        description: "Enter a character, filter it, and move to the next cell."
      },
      %Meta.Keyboard{
        keys: "Enter",
        description: "Submits the enclosing form."
      },
      %Meta.Keyboard{
        keys: "Paste",
        description: "Fills the cells from the focused position with the filtered clipboard text."
      }
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "disabled",
        description: "The pin input is disabled.",
        selector: ~s([data-element="pin_input"][data-disabled])
      },
      %Meta.State{
        name: "readonly",
        description: "The pin input is read-only.",
        selector: ~s([data-element="pin_input"][data-readonly])
      },
      %Meta.State{
        name: "invalid",
        description: "The pin input has at least one error.",
        selector: ~s([data-element="pin_input"][data-invalid])
      },
      %Meta.State{
        name: "required",
        description: "The code must be complete.",
        selector: ~s([data-element="pin_input"][data-required])
      },
      %Meta.State{
        name: "complete",
        description: "Every cell holds a character.",
        selector: ~s([data-element="pin_input"][data-complete])
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    resolved = resolve(assigns)
    errors = field_errors(assigns)
    invalid? = errors != []
    description_id = Field.description_id(resolved.id, Map.get(assigns, :description))
    label_id = label_id(resolved.id, Map.get(assigns, :label))
    labelled_by = labelled_by(Map.get(assigns, :rest, %{}), label_id)

    described_by =
      Map.get(assigns, :rest, %{})
      |> Field.described_by([description_id, Field.error_ids(resolved.id, errors)])
      |> blank_to_nil()

    required = Map.get(assigns, :required, false)

    %{
      root: %{
        "id" => resolved.id,
        "phx-hook" => "FlintUI.PinInput",
        "data-element" => "pin_input",
        "data-part" => "root",
        "role" => "group",
        "data-type" => resolved.type,
        "data-length" => Integer.to_string(resolved.length),
        "data-pattern" => Map.get(assigns, :pattern),
        "data-mask" => Map.get(assigns, :mask, false),
        "data-disabled" => Map.get(assigns, :disabled, false),
        "data-readonly" => Map.get(assigns, :readonly, false),
        "data-required" => required,
        "data-invalid" => invalid?,
        "data-complete" => resolved.complete,
        "data-required-message" => required && required_message(assigns),
        "aria-labelledby" => labelled_by,
        "aria-describedby" => described_by,
        "aria-invalid" => invalid? && "true",
        "aria-required" => required && "true"
      },
      label_group: %{
        "data-part" => "label_group"
      },
      label: %{
        "data-part" => "label",
        "id" => label_id
      },
      label_text: %{
        "data-part" => "label_text"
      },
      description: %{
        "data-part" => "description",
        "id" => description_id
      },
      group: %{
        "data-part" => "group"
      },
      input: %{
        "data-part" => "input",
        "data-field-control" => true,
        "spellcheck" => "false",
        "autocapitalize" => "off"
      },
      hidden_input: %{
        "data-part" => "hidden_input",
        "type" => "hidden",
        "autocomplete" => "off"
      },
      error: %{
        "data-part" => "error"
      },
      error_icon: %{
        "data-part" => "error_icon",
        "aria-hidden" => "true"
      }
    }
  end

  # The public attrs are also the docs API, so keep `doc: false` on internal
  # connectors only.
  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  # The styled wrapper puts its presentational hooks, and the raw color's inline
  # inputs, on the group root while the caller's global attributes stay on the
  # group as well. This connector is internal.
  attr :root_attrs, :map, default: %{}, doc: false

  attr :id, :any,
    default: nil,
    doc:
      "The group id. Derived from `field` when omitted, and generated when neither is given. The cells derive their ids from it."

  attr :name, :any,
    doc:
      "The form parameter name. Derived from `field` when omitted. The hidden input submits the joined code under it."

  attr :label, :string, default: nil, doc: "The group label."

  attr :value, :any,
    doc:
      "The current code. Derived from `field` when omitted. Excess characters are truncated and disallowed characters are filtered."

  attr :length, :integer,
    default: @default_length,
    doc: "The number of cells."

  attr :type, :string,
    values: @types,
    default: "alphanumeric",
    doc:
      "The accepted characters: `alphanumeric` for ASCII letters and digits, `numeric` for digits only, or `regex` for characters matching `pattern`."

  attr :pattern, :string,
    default: nil,
    doc:
      "A JavaScript-compatible regular expression source used when `type` is `regex`, such as `[0-3]` or `^[a-z]$`. Required for the `regex` type."

  attr :inputmode, :string,
    default: nil,
    doc:
      "The mobile keyboard. Inferred from `type` when omitted: `numeric` for the numeric type, `text` otherwise."

  attr :mask, :boolean,
    default: false,
    doc: "Whether the cells render as password inputs, hiding the typed characters."

  attr :one_time_code, :boolean,
    default: false,
    doc:
      "Whether the cells advertise `autocomplete=\"one-time-code\"`, so mobile keyboards, the operating system, and password managers can offer a received code."

  attr :placeholder, :string,
    default: nil,
    doc: "The placeholder character shown in every empty cell."

  attr :field, Phoenix.HTML.FormField,
    doc: "A form field struct retrieved from the form, for example `@form[:code]`."

  attr :errors, :list,
    default: [],
    doc:
      "Error messages, as translated strings or raw `{message, options}` tuples. A field's own errors are used when `field` is given."

  attr :description, :string,
    default: nil,
    doc: "Explanatory text shown below the cells and linked with `aria-describedby`."

  attr :disabled, :boolean,
    default: false,
    doc: "Whether the pin input is disabled."

  attr :readonly, :boolean,
    default: false,
    doc: "Whether the code is read-only. A read-only code still submits."

  attr :required, :boolean,
    default: false,
    doc:
      "Whether the code must be complete. The first cell gets the native requirement and the hook extends it to the whole code."

  attr :required_message, :string,
    default: @default_required_message,
    doc:
      "The custom validity message the hook shows while a required code is incomplete. The hook sets it through `setCustomValidity` on the first cell."

  attr :class, :any, default: nil, doc: "Additional classes for the group root."

  attr :rest, :global,
    include: ~w(autofocus form tabindex),
    doc:
      "Additional HTML and LiveView attributes, rendered on the group root. `form` is also forwarded to the cells and the hidden input, and `autofocus` focuses the first cell."

  @impl true
  def render(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, id: assigns[:id] || field.id, errors: errors)
    |> assign_new(:name, fn -> field.name end)
    |> assign_new(:value, fn -> field.value end)
    |> render()
  end

  def render(assigns) do
    assigns = prepare(assigns)

    ~H"""
    <div {@parts[:root]} {@root_attrs} class={@class} {@rest}>
      <div :if={@label || @description} {@parts[:label_group]}>
        <span :if={@label} {@parts[:label]}>
          <span {@parts[:label_text]}>{@label}</span>
        </span>
        <p :if={@description} id={@description_id} {@parts[:description]}>{@description}</p>
      </div>
      <div {@parts[:group]}>
        <input
          :for={{char, index} <- Enum.with_index(@chars)}
          {@parts[:input]}
          id={segment_id(@root_id, index)}
          type={if @mask, do: "password", else: "text"}
          inputmode={@input_mode}
          autocomplete={if @one_time_code, do: "one-time-code", else: "off"}
          value={char}
          placeholder={@placeholder}
          data-index={index}
          data-filled={char != ""}
          aria-label={"#{@segment_label} #{index + 1} of #{@length}"}
          aria-describedby={@described_by}
          aria-invalid={@invalid && "true"}
          aria-required={@required && "true"}
          disabled={@disabled}
          readonly={@readonly}
          required={@required and index == 0}
          autofocus={index == 0 and @autofocus}
          form={@form}
        />
        <input
          :if={@name}
          {@parts[:hidden_input]}
          name={@name}
          value={@value}
          disabled={@disabled}
          form={@form}
        />
      </div>
      <p
        :for={{message, index} <- Enum.with_index(@errors, 1)}
        id={Field.error_id(@root_id, index)}
        {@parts[:error]}
      >
        <Field.error_icon attrs={@parts[:error_icon]} />
        {message}
      </p>
    </div>
    """
  end

  defp prepare(assigns) do
    parts = assigns.flint_parts
    resolved = resolve(assigns)
    errors = Field.translate_errors(Map.get(assigns, :errors) || [])
    invalid? = errors != []
    root_id = parts[:root]["id"]
    description_id = parts[:description]["id"]

    described_by =
      Map.get(assigns, :rest, %{})
      |> Field.described_by([description_id, Field.error_ids(root_id, errors)])
      |> blank_to_nil()

    rest = Map.get(assigns, :rest, %{})
    form = Field.rest_attr(rest, :form)
    autofocus = Field.rest_attr(rest, :autofocus)

    # The root part already carries the combined ARIA ids and the caller's
    # label id, so drop the raw copies before spreading the rest.
    rest =
      Map.drop(rest, [
        :form,
        "form",
        :autofocus,
        "autofocus",
        :"aria-labelledby",
        "aria-labelledby",
        :"aria-describedby",
        "aria-describedby",
        :"aria-invalid",
        "aria-invalid"
      ])

    assign(assigns,
      parts: parts,
      root_id: root_id,
      type: resolved.type,
      length: resolved.length,
      value: resolved.value,
      chars: resolved.chars,
      complete: resolved.complete,
      errors: errors,
      invalid: invalid?,
      description_id: description_id,
      described_by: described_by,
      segment_label: segment_label(resolved.type),
      input_mode: input_mode(assigns, resolved.type),
      mask: Map.get(assigns, :mask, false),
      one_time_code: Map.get(assigns, :one_time_code, false),
      placeholder: Map.get(assigns, :placeholder),
      disabled: Map.get(assigns, :disabled, false),
      readonly: Map.get(assigns, :readonly, false),
      required: Map.get(assigns, :required, false),
      form: form,
      autofocus: autofocus,
      rest: rest
    )
  end

  # Everything the markup and the hook need, resolved once from assigns.
  # `build_attrs/1` runs before `render/1`, so both paths derive the same id,
  # type, length, and value, including the field value when one is bound.
  defp resolve(assigns) do
    type = type(assigns)
    length = cell_count(assigns)
    matcher = matcher!(type, Map.get(assigns, :pattern))
    value = assigns |> raw_value() |> sanitize(matcher, length)
    chars = pad(String.graphemes(value), length)

    %{
      id: root_id(assigns),
      type: type,
      length: length,
      value: value,
      chars: chars,
      complete: String.length(value) == length
    }
  end

  defp raw_value(assigns) do
    case Map.get(assigns, :value) do
      nil ->
        case Map.get(assigns, :field) do
          %Phoenix.HTML.FormField{value: value} -> value
          _ -> nil
        end

      value ->
        value
    end
  end

  defp sanitize(nil, _matcher, _length), do: ""

  defp sanitize(value, matcher, length) do
    value
    |> to_string()
    |> String.graphemes()
    |> Enum.filter(matcher)
    |> Enum.take(length)
    |> Enum.join()
  end

  defp pad(chars, length), do: Enum.take(chars ++ List.duplicate("", length), length)

  defp type(assigns) do
    case Map.get(assigns, :type) do
      nil ->
        "alphanumeric"

      type when type in @types ->
        type

      type ->
        raise ArgumentError,
              "expected type to be one of #{inspect(@types)}, got: #{inspect(type)}"
    end
  end

  defp cell_count(assigns) do
    case Map.get(assigns, :length, @default_length) do
      length when is_integer(length) and length > 0 ->
        length

      length ->
        raise ArgumentError,
              "expected length to be a positive integer, got: #{inspect(length)}"
    end
  end

  defp matcher!("alphanumeric", _pattern) do
    fn char -> Regex.match?(~r/\A[A-Za-z0-9]\z/, char) end
  end

  defp matcher!("numeric", _pattern) do
    fn char -> Regex.match?(~r/\A[0-9]\z/, char) end
  end

  defp matcher!("regex", pattern) when is_binary(pattern) and pattern != "" do
    case Regex.compile(pattern) do
      {:ok, regex} ->
        fn char -> Regex.match?(regex, char) end

      {:error, reason} ->
        raise ArgumentError,
              "expected pattern to be a valid regular expression, got: #{inspect(pattern)} " <>
                "(#{inspect(reason)})"
    end
  end

  defp matcher!("regex", pattern) do
    raise ArgumentError,
          "expected pattern to be set when type is \"regex\", got: #{inspect(pattern)}"
  end

  defp matcher!(type, _pattern) do
    raise ArgumentError, "expected type to be one of #{inspect(@types)}, got: #{inspect(type)}"
  end

  defp input_mode(assigns, type) do
    case Map.get(assigns, :inputmode) do
      nil ->
        if type == "numeric", do: "numeric", else: "text"

      mode when mode in @input_modes ->
        mode

      mode ->
        raise ArgumentError,
              "expected inputmode to be one of #{inspect(@input_modes)}, got: #{inspect(mode)}"
    end
  end

  defp segment_label("numeric"), do: "Digit"
  defp segment_label(_type), do: "Character"

  defp required_message(assigns) do
    case Map.get(assigns, :required_message) do
      message when is_binary(message) and message != "" -> message
      _ -> @default_required_message
    end
  end

  defp label_id(_id, nil), do: nil
  defp label_id(_id, ""), do: nil
  defp label_id(id, _label), do: "#{id}-label"

  defp labelled_by(rest, label_id) do
    [Field.rest_attr(rest, :"aria-labelledby"), label_id]
    |> List.wrap()
    |> Enum.reject(&Field.blank?/1)
    |> Enum.join(" ")
    |> blank_to_nil()
  end

  defp blank_to_nil(""), do: nil
  defp blank_to_nil(value), do: value

  defp segment_id(root_id, index), do: "#{root_id}-#{index + 1}"

  defp root_id(assigns) do
    case Map.get(assigns, :id) do
      id when is_binary(id) and id != "" ->
        id

      _ ->
        case Map.get(assigns, :field) do
          %Phoenix.HTML.FormField{id: id} when is_binary(id) and id != "" -> id
          _ -> FlintUI.API.use_id("fl-pin-input")
        end
    end
  end

  defp field_errors(%{field: %Phoenix.HTML.FormField{} = field}) do
    if Phoenix.Component.used_input?(field), do: Field.translate_errors(field.errors), else: []
  end

  defp field_errors(assigns), do: Field.translate_errors(Map.get(assigns, :errors) || [])
end
