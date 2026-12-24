defmodule FlintUI.Base.Input do
  @moduledoc """
  Renders a form control with its label, optional sublabel, hint, description,
  help, and error messages.

  `input` follows the same contract as the `input/1` function that `phx.new`
  generates in `MyAppWeb.CoreComponents`: the same attributes, the same input
  types, the same `Phoenix.HTML.FormField` handling, and the same
  `options_for_select/2` and `normalize_value/2` behavior. Replacing the core
  function with the generated FlintUI wrapper keeps existing forms working:

      <.input field={@form[:email]} type="email" label="Email" />

      <.input name="search" type="search" placeholder="Search" />

  It also renders a label, a sublabel, a hint, a description, a help, and every
  error so the field is one accessible unit instead of a bare control. The headless layer
  is unstyled; the generated styled component maps `size` and `radius` onto
  `data-*` hooks.

  ## Label, sublabel, hint, description, and help

  `label` names the control and `sublabel` adds a short muted qualifier beside
  it. `hint` adds a short muted note at the end of the same label row. `hint`,
  `sublabel`, and the label sit inside the label element and are announced with
  the control's name. `description` renders explanatory text between the label
  and the control; `help` renders supporting text below the control. The
  description and help sit outside the label and are linked with
  `aria-describedby`.

      <.input
        name="email"
        type="email"
        label="Email"
        sublabel="Required"
        description="We use this address for account recovery."
        help="We never share it."
      />

  The label and description branches apply to the text-like, `select`, and
  `textarea` types. A `hidden` input renders only the native control; the
  `checkbox` type uses the standalone `FlintUI.Base.checkbox` contract for its label
  and description.

  ## Field structs

  Pass a `Phoenix.HTML.FormField` from a form built with `to_form/2` and the
  component derives the `id`, `name`, `value`, and errors. Errors only show once
  the field has been used (`Phoenix.Component.used_input?/1`), so a form does not
  display errors before the first submit.

      <.form for={@form} id="user-form">
        <.input field={@form[:email]} type="email" label="Email" />
      </.form>

  `multiple` selects derive a `name` with a `[]` suffix.

  ## Types

  `type` accepts the same values as the core component: `checkbox`, `color`,
  `date`, `datetime-local`, `email`, `file`, `month`, `number`, `password`,
  `search`, `select`, `tel`, `text`, `textarea`, `time`, `url`, `week`, and
  `hidden`.

  `checkbox` renders a hidden `"false"` input before the checkbox when a `name`
  is set, so an unchecked box still submits a value. `select` takes `options` in
  the shape `options_for_select/2` accepts, an optional `prompt`, and supports
  `multiple`. `hidden` renders only the input; it has no label or errors.

  For a standalone textarea with the resize and autogrow props, use
  `FlintUI.Base.textarea`. The `textarea` type stays for `CoreComponents` parity and
  for the prefix and suffix slots.

  FlintUI keeps the native `<select>` control for its popup and keyboard
  behavior. The styled theme replaces the platform indicator with a decorative
  chevron so it matches the rest of the system. For custom option content,
  filtering, and multiple values, use `FlintUI.Base.select`; this one stays progressive
  and usable without JavaScript.

  ## Prefix and suffix slots

  Four slots frame the control. `:inner_prefix` and `:inner_suffix` render inside
  the control's border; `:outer_prefix` and `:outer_suffix` render outside it, on
  either side of the control box.

      <.input name="price" label="Price">
        <:inner_prefix>$</:inner_prefix>
        <:inner_suffix>USD</:inner_suffix>
      </.input>

      <.input name="domain" label="Domain" value="acme">
        <:outer_prefix>https://</:outer_prefix>
        <:outer_suffix>.example.com</:outer_suffix>
      </.input>

  The inner slots sit inside the `<label>`, so keep their content decorative or
  textual. Put interactive content, such as a reveal or clear button, in an outer
  slot.

  Each slot also takes a `class` attribute. The class lands on the wrapper the
  slot renders, so you can tint, pad, or type an affix without wrapping its
  content:

      <.input name="price" label="Price">
        <:inner_prefix class="fl-text-muted">$</:inner_prefix>
        <:inner_suffix class="fl-text-muted">USD</:inner_suffix>
      </.input>

  The styled theme renders the outer slots as addons: they share the control's
  fill and height, join its border so the group has a single seam, and keep only
  the free end rounded. A styled button placed directly in an outer slot becomes
  the segment itself; give it the same `size` as the input.

  The slots apply to text inputs, `select`, and `textarea`; the `checkbox` and
  `hidden` branches do not render them.

  ## Clear button

  `clearable` adds a clear button to the text-like branches. The button renders
  only while the control has a value, and `clear_label` sets its accessible
  name. Clearing empties the native control and dispatches `input` and `change`
  events through it, so an enclosing form's `phx-change` sees the new value.

      <.input
        id="search"
        name="search"
        label="Search"
        value="accessibility"
        clearable
      />

  The button sits outside the `<label>`, so it does not become part of the
  control's accessible name, and the styled theme places it over the end of the
  control box. A disabled or read-only field hides it.

  The `select`, `textarea`, `checkbox`, and `hidden` branches ignore
  `clearable`; use `FlintUI.Base.select` for a clearable custom select. Give the
  field an `id` or `name` so the hook's root id stays stable across LiveView
  renders; without either a generated id is used.

  ## Errors

  `errors` accepts translated strings and raw `{message, options}` tuples.
  `FlintUI.Helpers` interpolates tuples by default and can reuse Gettext
  translations when a backend is configured:

      config :flint_ui, :gettext_backend, MyAppWeb.Gettext

  A custom translator can still be configured with `:translate_error`; it
  accepts `{module, function}`, `{module, function, extra_args}` (the error tuple
  is passed first), or a one-arity function. See `FlintUI.Helpers` for details.

  An invalid control carries `aria-invalid="true"` and an `aria-describedby`
  pointing at its description, help, and error messages, so assistive technology
  reads the supporting text with the field. A caller-supplied `aria-describedby`
  is preserved and the generated ids are appended.

  Every error is preceded by a decorative warning icon. The icon is inline SVG,
  so it does not depend on an icon set, and it is hidden from assistive
  technology because the message text carries the meaning.

  ## Accessibility

  Always give the control an accessible name. `label` renders a `<label>` that
  wraps the control, so the association works even without an `id`; an explicit
  `id` also sets `for`. When you omit `label`, supply `aria-label` or
  `aria-labelledby`.

  Each native control keeps its semantics and keyboard behavior: inputs expose a
  `textbox` role (or the type-specific role), `select` exposes `combobox` or
  `listbox` depending on `multiple`, `textarea` exposes `textbox` with multiline
  behavior, and a checkbox exposes `checkbox`. The select's styled chevron is
  decorative and hidden from assistive technology; the native select remains the
  interactive element. Errors are text, not color alone, and the control is
  marked invalid for assistive technology.

  The checkbox keeps a real, focusable native input. The styled theme paints the
  visible box on a decorative indicator around it, so forced-colors mode and
  screen readers still see the native control. The label is the checkbox's
  accessible name when `label` is set.

  Disabled controls render the native `disabled` attribute. Read-only controls
  keep their value selectable but not editable.

  Inner prefix and suffix content sits inside the label, so its text contributes
  to the control's accessible name; hide decorative icons with `aria-hidden`.
  Outer slots sit outside the label and are read in DOM order. Give an
  interactive outer control its own accessible name.

  ## Keyboard

  Keyboard behavior comes from the native control:

  - `Tab` - moves focus into and out of the control.
  - `Enter` - submits the form from a single-line input. Ignored by a textarea,
    where it inserts a newline.
  - `Space` - toggles a checkbox; opens or selects in a native select.
  - `Arrow keys` - move through native radio/select options and date segments.
  """

  use FlintUI.Component

  use FlintUI.Behavior, hook: "FlintUI.Input"

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "input", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the field root."},
        %{
          name: "[data-type]",
          value: "string",
          doc:
            "The input type, such as `text`, `select`, `textarea`, or `checkbox`. Drives the per-type theme rules."
        },
        %{
          name: "[data-invalid]",
          value: "boolean",
          doc: "Present when the field has at least one error."
        },
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when the control is disabled."
        },
        %{
          name: "[data-readonly]",
          value: "boolean",
          doc: "Present when the control is read-only."
        },
        %{
          name: "id",
          value: "string",
          doc:
            "The root id that anchors the clear-button hook. Present only when `clearable` is set on a text-like input."
        },
        %{
          name: "phx-hook",
          value: "FlintUI.Input",
          doc:
            "The JS hook that toggles the clear button and clears the native control. Present only when `clearable` is
            set."
        },
        %{
          name: "[data-clearable]",
          value: "boolean",
          doc: "Present when the text-like input renders a clear button."
        }
      ],
      row: [
        %{
          name: "[data-part]",
          value: "row",
          doc:
            "The control row for text inputs, `select`, and `textarea`. It places the outer slots on either side of the
            control box."
        }
      ],
      outer_prefix: [
        %{
          name: "[data-part]",
          value: "outer_prefix",
          doc:
            "Content outside the control border, before the label. It sits outside the `<label>`, so it may contain an
            interactive control."
        }
      ],
      label_group: [
        %{
          name: "[data-part]",
          value: "label_group",
          doc:
            "The label stack. It holds the label and the description so the label and its supporting text share one
            rhythm."
        }
      ],
      label: [
        %{
          name: "[data-part]",
          value: "label",
          doc:
            "The field label and control box. It wraps the native control, so it names the control even without an `id`;
            a checkbox's label also wraps its indicator."
        },
        %{name: "for", value: "string", doc: "The control id, when one is present."}
      ],
      label_text: [
        %{
          name: "[data-part]",
          value: "label_text",
          doc:
            "The label text for text inputs, `select`, and `textarea`. It spans the control row above the box, so a
            field with an outer prefix keeps its label aligned with the rest of the form."
        }
      ],
      sublabel: [
        %{
          name: "[data-part]",
          value: "sublabel",
          doc: "A short muted qualifier shown after the label text, such as `Optional`."
        }
      ],
      hint: [
        %{
          name: "[data-part]",
          value: "hint",
          doc:
            "Hint text shown inline after the label and sublabel. It stays inside the label, so it is announced with the
            control's name."
        }
      ],
      indicator: [
        %{
          name: "[data-part]",
          value: "indicator",
          doc:
            "The decorative box around a checkbox's native input. The theme paints the box and check mark; the native
            input stays focusable above it."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The indicator is decorative; the native checkbox carries the semantics."
        }
      ],
      check: [
        %{
          name: "[data-part]",
          value: "check",
          doc:
            "The inline SVG check mark shown while a checkbox is checked. The theme swaps it for a dash while
            the native input is indeterminate."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The check mark is decorative; the native checkbox carries the state."
        }
      ],
      box: [
        %{
          name: "[data-part]",
          value: "box",
          doc:
            "The bordered control surface for text inputs, `select`, and `textarea`. It holds the inner slots
            and the native control."
        },
        %{
          name: "[data-field-control]",
          value: "boolean",
          doc: "Opts the control surface into the shared field primitive."
        }
      ],
      inner_prefix: [
        %{
          name: "[data-part]",
          value: "inner_prefix",
          doc:
            "Content inside the control border, before the native control. It sits inside the `<label>`,
            so keep it decorative or textual."
        }
      ],
      control: [
        %{
          name: "[data-part]",
          value: "control",
          doc:
            "The native `input`, `select`, or `textarea`, which carries the field's HTML and LiveView attributes."
        },
        %{
          name: "id",
          value: "string",
          doc: "The control id, derived from the field when one is not passed."
        },
        %{
          name: "name",
          value: "string",
          doc: "The form parameter name, with a `[]` suffix for multiple selects."
        },
        %{
          name: "type",
          value: "string",
          doc: "The input type. Omitted on `select` and `textarea`."
        },
        %{name: "aria-invalid", value: "\"true\"", doc: "Set when the field has errors."},
        %{
          name: "aria-describedby",
          value: "string",
          doc: "The help and error message ids, appended to a caller-supplied value."
        }
      ],
      select_indicator: [
        %{
          name: "[data-part]",
          value: "select_indicator",
          doc:
            "The decorative chevron over a native single-value select. The theme hides the platform indicator
            and paints this chevron instead; the native select keeps its popup and semantics."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The chevron is decorative; the native select carries the state."
        }
      ],
      inner_suffix: [
        %{
          name: "[data-part]",
          value: "inner_suffix",
          doc:
            "Content inside the control border, after the native control. It sits inside the `<label>`,
            so keep it decorative or textual."
        }
      ],
      description: [
        %{
          name: "[data-part]",
          value: "description",
          doc:
            "Explanatory text shown between the label and the control and exposed through `aria-describedby`."
        },
        %{name: "id", value: "string", doc: "The description id, derived from the control id."}
      ],
      clear: [
        %{
          name: "[data-part]",
          value: "clear",
          doc:
            "The optional native button that clears a text-like input. It sits outside the `<label>`."
        },
        %{
          name: "type",
          value: "button",
          doc: "Prevents the button from submitting an enclosing form."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible clear label, from `clear_label`."
        },
        %{
          name: "hidden",
          value: "boolean",
          doc: "Present while the control is empty, disabled, or read-only."
        },
        %{
          name: "disabled",
          value: "boolean",
          doc: "Present while the control is disabled or read-only."
        }
      ],
      outer_suffix: [
        %{
          name: "[data-part]",
          value: "outer_suffix",
          doc:
            "Content outside the control border, after the label. It sits outside the `<label>`,
            so it may contain an interactive control."
        }
      ],
      help: [
        %{
          name: "[data-part]",
          value: "help",
          doc: "Help text shown below the control and exposed through `aria-describedby`."
        },
        %{name: "id", value: "string", doc: "The help id, derived from the control id."}
      ],
      error: [
        %{
          name: "[data-part]",
          value: "error",
          doc:
            "One error message. Each message carries its own id and is exposed through `aria-describedby`."
        },
        %{
          name: "id",
          value: "string",
          doc: "The error id, derived from the control id and the message index."
        }
      ],
      error_icon: [
        %{
          name: "[data-part]",
          value: "error_icon",
          doc: "The decorative warning icon that precedes each error message."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The icon is decorative; the error text carries the message."
        }
      ]
    ],
    states: [
      {"invalid", attr: "[data-invalid]", doc: "The field has at least one error."},
      {"disabled", attr: "[data-disabled]", doc: "The control is disabled."},
      {"readonly", attr: "[data-readonly]", doc: "The control is read-only."}
    ]
  ]

  alias FlintUI.Field

  @types ~w(checkbox color date datetime-local email file month number password
            search select tel text textarea time url week hidden)

  @non_clearable_types ~w(checkbox hidden select textarea)

  @impl true
  def meta do
    %Meta{
      name: :input,
      type: :form,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{keys: "Tab", description: "Moves focus into and out of the control."},
      %Meta.Keyboard{
        keys: "Enter",
        description:
          "Submits the form from a single-line input. A textarea inserts a newline instead."
      },
      %Meta.Keyboard{
        keys: "Space",
        description: "Toggles a checkbox, or opens a native select."
      },
      %Meta.Keyboard{
        keys: "Arrow keys",
        description: "Move through native select options and date segments."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    derived = derive(assigns)
    rest = Map.get(assigns, :rest, %{})
    clearable? = clearable?(assigns)

    %{
      root: %{
        "id" => clearable? && clear_root_id(assigns),
        "phx-hook" => clearable? && hook_name(),
        "data-element" => "input",
        "data-part" => "root",
        "data-type" => derived.type,
        "data-invalid" => derived.errors != [],
        "data-disabled" => Field.present?(Field.rest_attr(rest, :disabled)),
        "data-readonly" => Field.present?(Field.rest_attr(rest, :readonly)),
        "data-clearable" => clearable?
      },
      row: %{
        "data-part" => "row"
      },
      outer_prefix:
        slot_class(
          %{
            "data-part" => "outer_prefix"
          },
          assigns,
          :outer_prefix
        ),
      label_group: %{
        "data-part" => "label_group"
      },
      label: %{
        "data-part" => "label",
        "for" => derived.id
      },
      label_text: %{
        "data-part" => "label_text"
      },
      sublabel: %{
        "data-part" => "sublabel"
      },
      hint: %{
        "data-part" => "hint"
      },
      box: %{
        "data-part" => "box",
        "data-field-control" => true
      },
      inner_prefix:
        slot_class(
          %{
            "data-part" => "inner_prefix"
          },
          assigns,
          :inner_prefix
        ),
      indicator: %{
        "data-part" => "indicator",
        "aria-hidden" => "true"
      },
      check: %{
        "data-part" => "check",
        "aria-hidden" => "true"
      },
      control: %{
        "data-part" => "control"
      },
      select_indicator: %{
        "data-part" => "select_indicator",
        "aria-hidden" => "true"
      },
      inner_suffix:
        slot_class(
          %{
            "data-part" => "inner_suffix"
          },
          assigns,
          :inner_suffix
        ),
      clear: %{
        "data-part" => "clear",
        "type" => "button",
        "aria-label" => Map.get(assigns, :clear_label, "Clear")
      },
      outer_suffix:
        slot_class(
          %{
            "data-part" => "outer_suffix"
          },
          assigns,
          :outer_suffix
        ),
      description: %{
        "data-part" => "description"
      },
      help: %{
        "data-part" => "help"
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

  # A slot's `class` styles the wrapper the slot renders, so the caller can
  # tint or pad an affix without reaching into its content.
  defp slot_class(attrs, assigns, slot) do
    case Map.get(assigns, slot) do
      [entry | _] -> Field.put_present(attrs, "class", Map.get(entry, :class))
      _ -> attrs
    end
  end

  # The public attrs are also the docs API, so keep `doc: false` on internal
  # connectors only.
  @doc false

  schema_attrs(:render,
    attrs: [
      # The styled wrapper puts its presentational hooks on the field root while the
      # caller's global attributes stay on the native control. This connector is
      # internal, like `FlintUI.Base.Indicator`'s `badge_attrs`.
      %{name: :root_attrs, type: :map, default: %{}, doc: false},
      %{
        name: :id,
        type: :any,
        default: nil,
        doc: "The control id. Derived from `field` when omitted."
      },
      %{
        name: :name,
        type: :any,
        doc:
          "The form parameter name. Derived from `field` when omitted, with a `[]` suffix for multiple selects."
      },
      %{name: :label, type: :string, default: nil, doc: "The field label."},
      %{
        name: :sublabel,
        type: :string,
        default: nil,
        doc: "A short qualifier shown beside the label, such as `Optional` or `Required`."
      },
      %{
        name: :description,
        type: :string,
        default: nil,
        doc:
          "Explanatory text shown between the label and the control and linked with `aria-describedby`."
      },
      %{name: :value, type: :any, doc: "The control value. Derived from `field` when omitted."},
      %{
        name: :type,
        type: :string,
        default: "text",
        values: @types,
        doc:
          "The input type. `select`, `textarea`, `checkbox`, and `hidden` have dedicated markup."
      },
      %{
        name: :field,
        type: Phoenix.HTML.FormField,
        doc: "A form field struct retrieved from the form, for example `@form[:email]`."
      },
      %{
        name: :errors,
        type: :list,
        default: [],
        doc:
          "Error messages, as translated strings or raw `{message, options}` tuples. A field's own errors are used when
          `field` is given."
      },
      %{
        name: :checked,
        type: :boolean,
        doc: "The checked flag for checkbox inputs. When omitted, the value is normalized like
          `Phoenix.HTML.Form.normalize_value/2`."
      },
      %{name: :prompt, type: :string, default: nil, doc: "The prompt option for select inputs."},
      %{
        name: :options,
        type: :list,
        doc: "The options to pass to `Phoenix.HTML.Form.options_for_select/2`."
      },
      %{
        name: :multiple,
        type: :boolean,
        default: false,
        doc: "The multiple flag for select and file inputs."
      },
      %{
        name: :hint,
        type: :string,
        default: nil,
        doc:
          "Hint text shown inline after the label and sublabel, at the end of the label row. It is announced with the
          control's name."
      },
      %{
        name: :help,
        type: :string,
        default: nil,
        doc: "Supporting text shown below the control and linked with `aria-describedby`."
      },
      %{
        name: :clearable,
        type: :boolean,
        default: false,
        doc:
          "Whether to render a clear button on a text-like input while it has a value. Ignored by the `select`,
          `textarea`, `checkbox`, and `hidden` branches."
      },
      %{
        name: :clear_label,
        type: :string,
        default: "Clear",
        doc: "The accessible name of the clear button."
      },
      %{
        name: :class,
        type: :any,
        default: nil,
        doc: "Additional classes for the native control."
      },
      %{
        name: :error_class,
        type: :any,
        default: nil,
        doc: "Additional classes for the native control while the field has errors."
      },
      %{
        name: :rest,
        type: :global,
        include:
          ~w(accept autocomplete autocapitalize capture cols dirname disabled enterkeyhint form
         inputmode list max maxlength min minlength multiple pattern placeholder readonly
         required rows size spellcheck step),
        doc: "Additional HTML and LiveView attributes, rendered on the native control."
      }
    ],
    slots: [
      %{
        name: :inner_prefix,
        doc:
          "Content inside the control border, before the native control. Keep it decorative or textual; use
          `:outer_prefix` for interactive content.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the inner prefix wrapper."}
        ]
      },
      %{
        name: :inner_suffix,
        doc:
          "Content inside the control border, after the native control. Keep it decorative or textual; use
          `:outer_suffix` for interactive content.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the inner suffix wrapper."}
        ]
      },
      %{
        name: :outer_prefix,
        doc:
          "Content outside the control border, before the label. It may contain interactive content.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the outer prefix wrapper."}
        ]
      },
      %{
        name: :outer_suffix,
        doc:
          "Content outside the control border, after the label. It may contain interactive content.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the outer suffix wrapper."}
        ]
      }
    ]
  )

  @impl true
  def render(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, id: assigns[:id] || field.id, errors: errors)
    |> assign_new(:name, fn ->
      if assigns[:multiple], do: field.name <> "[]", else: field.name
    end)
    |> assign_new(:value, fn -> field.value end)
    |> render()
  end

  def render(%{type: "hidden"} = assigns) do
    assigns = prepare(assigns)

    ~H"""
    <input
      type="hidden"
      id={@id}
      name={@name}
      value={@value}
      {@rest}
      {@flint_parts[:root]}
      {@root_attrs}
    />
    """
  end

  def render(%{type: "checkbox"} = assigns) do
    assigns =
      assigns
      |> prepare()
      |> assign(:checked, checked?(assigns))

    ~H"""
    <div {@flint_parts[:root]} {@root_attrs}>
      <input
        type="hidden"
        name={@name}
        value="false"
        disabled={Field.rest_attr(@rest, :disabled)}
        form={Field.rest_attr(@rest, :form)}
      />
      <div {@flint_parts[:label_group]}>
        <label {@flint_parts[:label]}>
          <span {@flint_parts[:indicator]}>
            <svg
              {@flint_parts[:check]}
              viewBox="0 0 24 24"
              width="16"
              height="16"
              fill="none"
              focusable="false"
            >
              <path
                data-mark="check"
                d="M5 12.6 10 17.2 19 6.8"
                stroke="currentColor"
                stroke-width="2.8"
                stroke-linecap="round"
                stroke-linejoin="round"
              />
              <path
                data-mark="dash"
                d="M7 12h10"
                stroke="currentColor"
                stroke-width="2.8"
                stroke-linecap="round"
              />
            </svg>
            <input
              type="checkbox"
              id={@id}
              name={@name}
              value="true"
              checked={@checked}
              {@control_rest}
              {@flint_parts[:control]}
            />
          </span>
          <span
            :if={Field.present?(@label) or Field.present?(@sublabel) or Field.present?(@hint)}
            {@flint_parts[:label_text]}
          >
            <span :if={Field.present?(@label)}>{@label}</span>
            <span :if={Field.present?(@sublabel)} {@flint_parts[:sublabel]}>{@sublabel}</span>
            <span :if={Field.present?(@hint)} {@flint_parts[:hint]}>{@hint}</span>
          </span>
        </label>
        <p :if={Field.present?(@description)} id={@description_id} {@flint_parts[:description]}>
          {@description}
        </p>
      </div>
      <.chrome
        help={@help}
        help_id={@help_id}
        errors={@errors}
        id={@id}
        flint_parts={@flint_parts}
      />
    </div>
    """
  end

  def render(%{type: "select"} = assigns) do
    assigns = prepare(assigns)

    ~H"""
    <div {@flint_parts[:root]} {@root_attrs}>
      <.frame
        label={@label}
        sublabel={@sublabel}
        hint={@hint}
        description={@description}
        description_id={@description_id}
        outer_prefix={render_slot(@outer_prefix)}
        inner_prefix={render_slot(@inner_prefix)}
        inner_suffix={render_slot(@inner_suffix)}
        outer_suffix={render_slot(@outer_suffix)}
        clearable={@clearable}
        clear_hidden={@clear_hidden}
        clear_disabled={@clear_disabled}
        flint_parts={@flint_parts}
      >
        <select
          id={@id}
          name={@name}
          multiple={@multiple}
          {@control_rest}
          {@flint_parts[:control]}
        >
          <option :if={@prompt} value="">{@prompt}</option>
          {Phoenix.HTML.Form.options_for_select(@options || [], @value)}
        </select>
        <span :if={!@multiple} {@flint_parts[:select_indicator]}>
          <svg viewBox="0 0 24 24" fill="none" width="16" height="16" focusable="false">
            <path
              d="m6 9 6 6 6-6"
              stroke="currentColor"
              stroke-linecap="round"
              stroke-linejoin="round"
              stroke-width="2"
            />
          </svg>
        </span>
      </.frame>
      <.chrome
        help={@help}
        help_id={@help_id}
        errors={@errors}
        id={@id}
        flint_parts={@flint_parts}
      />
    </div>
    """
  end

  def render(%{type: "textarea"} = assigns) do
    assigns = prepare(assigns)

    ~H"""
    <div {@flint_parts[:root]} {@root_attrs}>
      <.frame
        label={@label}
        sublabel={@sublabel}
        hint={@hint}
        description={@description}
        description_id={@description_id}
        outer_prefix={render_slot(@outer_prefix)}
        inner_prefix={render_slot(@inner_prefix)}
        inner_suffix={render_slot(@inner_suffix)}
        outer_suffix={render_slot(@outer_suffix)}
        clearable={@clearable}
        clear_hidden={@clear_hidden}
        clear_disabled={@clear_disabled}
        flint_parts={@flint_parts}
      >
        <textarea
          id={@id}
          name={@name}
          {@control_rest}
          {@flint_parts[:control]}
        >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
      </.frame>
      <.chrome
        help={@help}
        help_id={@help_id}
        errors={@errors}
        id={@id}
        flint_parts={@flint_parts}
      />
    </div>
    """
  end

  def render(assigns) do
    assigns = prepare(assigns)

    ~H"""
    <div {@flint_parts[:root]} {@root_attrs}>
      <.frame
        label={@label}
        sublabel={@sublabel}
        hint={@hint}
        description={@description}
        description_id={@description_id}
        outer_prefix={render_slot(@outer_prefix)}
        inner_prefix={render_slot(@inner_prefix)}
        inner_suffix={render_slot(@inner_suffix)}
        outer_suffix={render_slot(@outer_suffix)}
        clearable={@clearable}
        clear_hidden={@clear_hidden}
        clear_disabled={@clear_disabled}
        flint_parts={@flint_parts}
      >
        <input
          type={@type}
          id={@id}
          name={@name}
          value={Phoenix.HTML.Form.normalize_value(@type, @value)}
          multiple={@type == "file" && @multiple}
          {@control_rest}
          {@flint_parts[:control]}
        />
      </.frame>
      <.chrome
        help={@help}
        help_id={@help_id}
        errors={@errors}
        id={@id}
        flint_parts={@flint_parts}
      />
    </div>
    """
  end

  defp frame(assigns) do
    ~H"""
    <div {@flint_parts[:row]}>
      <span :if={present?(@outer_prefix)} {@flint_parts[:outer_prefix]}>{@outer_prefix}</span>
      <div {@flint_parts[:label_group]}>
        <label {@flint_parts[:label]}>
          <span
            :if={Field.present?(@label) or Field.present?(@sublabel) or Field.present?(@hint)}
            {@flint_parts[:label_text]}
          >
            <span :if={Field.present?(@label)}>{@label}</span>
            <span :if={Field.present?(@sublabel)} {@flint_parts[:sublabel]}>{@sublabel}</span>
            <span :if={Field.present?(@hint)} {@flint_parts[:hint]}>{@hint}</span>
          </span>
          <span {@flint_parts[:box]}>
            <span :if={present?(@inner_prefix)} {@flint_parts[:inner_prefix]}>{@inner_prefix}</span>
            {render_slot(@inner_block)}
            <span :if={present?(@inner_suffix)} {@flint_parts[:inner_suffix]}>{@inner_suffix}</span>
          </span>
        </label>
        <p :if={Field.present?(@description)} id={@description_id} {@flint_parts[:description]}>
          {@description}
        </p>
      </div>
      <button
        :if={@clearable}
        {@flint_parts[:clear]}
        hidden={@clear_hidden}
        disabled={@clear_disabled}
      >
        <svg viewBox="0 0 24 24" fill="none" width="14" height="14" aria-hidden="true">
          <path
            d="M6 6l12 12M18 6L6 18"
            stroke="currentColor"
            stroke-linecap="round"
            stroke-width="2"
          />
        </svg>
      </button>
      <span :if={present?(@outer_suffix)} {@flint_parts[:outer_suffix]}>{@outer_suffix}</span>
    </div>
    """
  end

  defp chrome(assigns) do
    ~H"""
    <p :if={@help} id={@help_id} {@flint_parts[:help]}>{@help}</p>
    <p
      :for={{message, index} <- Enum.with_index(@errors, 1)}
      id={Field.error_id(@id, index)}
      {@flint_parts[:error]}
    >
      <Field.error_icon attrs={@flint_parts[:error_icon]} />
      {message}
    </p>
    """
  end

  # The root state hooks are computed before the field is unwrapped, so they
  # share the same derivation as `render/1`.
  defp derive(assigns) do
    case Map.get(assigns, :field) do
      %Phoenix.HTML.FormField{} = field ->
        errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

        %{
          type: Map.get(assigns, :type) || "text",
          id: Map.get(assigns, :id) || field.id,
          errors: Field.translate_errors(errors)
        }

      _ ->
        %{
          type: Map.get(assigns, :type) || "text",
          id: Map.get(assigns, :id),
          errors: Field.translate_errors(Map.get(assigns, :errors) || [])
        }
    end
  end

  defp clearable?(assigns) do
    Map.get(assigns, :clearable, false) and
      (Map.get(assigns, :type) || "text") not in @non_clearable_types
  end

  # The clear button's hook lives on the root, so the root needs an id that
  # survives LiveView patches. Prefer the control id, then a slug of the form
  # name, and only fall back to a generated id when the caller gave neither.
  defp clear_root_id(assigns) do
    case control_id(assigns) || name_id(assigns) do
      id when is_binary(id) and id != "" -> id <> "-field"
      _ -> FlintUI.API.use_id("fl-input")
    end
  end

  defp control_id(assigns) do
    case Map.get(assigns, :id) do
      id when is_binary(id) and id != "" ->
        id

      _ ->
        case Map.get(assigns, :field) do
          %Phoenix.HTML.FormField{id: id} when is_binary(id) and id != "" -> id
          _ -> nil
        end
    end
  end

  defp name_id(assigns) do
    case Map.get(assigns, :name) do
      name when is_binary(name) ->
        case name |> String.replace(~r/[^A-Za-z0-9_-]+/, "-") |> String.trim("-") do
          "" -> nil
          slug -> "fl-input-" <> slug
        end

      _ ->
        nil
    end
  end

  defp prepare(assigns) do
    errors = Field.translate_errors(assigns[:errors] || [])
    invalid? = errors != []
    id = assigns[:id]

    help_id =
      if Field.present?(id) and Field.present?(assigns[:help]), do: "#{id}-help"

    description_id = Field.description_id(id, assigns[:description])

    error_ids =
      if Field.present?(id) do
        errors
        |> Enum.with_index(1)
        |> Enum.map(fn {_message, index} -> Field.error_id(id, index) end)
      else
        []
      end

    described_by =
      [Field.rest_attr(assigns.rest, :"aria-describedby"), description_id, help_id, error_ids]
      |> List.flatten()
      |> Enum.reject(&Field.blank?/1)
      |> Enum.join(" ")

    control_class =
      Field.class_list([
        assigns[:class],
        invalid? && assigns[:error_class]
      ])

    control_rest =
      assigns.rest
      |> Map.drop([
        :"aria-invalid",
        "aria-invalid",
        :"aria-describedby",
        "aria-describedby"
      ])
      |> Field.put_present(:class, control_class)
      |> Field.put_present(:"aria-describedby", described_by)
      |> Field.put_present(:"aria-invalid", invalid? && "true")

    clearable? = clearable?(assigns)
    disabled? = Field.present?(Field.rest_attr(assigns.rest, :disabled))
    readonly? = Field.present?(Field.rest_attr(assigns.rest, :readonly))

    # Attributes declared without a default are absent when the caller omits
    # them, so give the templates a stable value.
    assign(assigns,
      name: assigns[:name],
      value: assigns[:value],
      options: assigns[:options],
      errors: errors,
      help_id: help_id,
      description_id: description_id,
      sublabel: assigns[:sublabel],
      description: assigns[:description],
      control_rest: control_rest,
      clearable: clearable?,
      clear_label: Map.get(assigns, :clear_label, "Clear"),
      clear_hidden: clearable? and (Field.blank?(assigns[:value]) or disabled? or readonly?),
      clear_disabled: disabled? or readonly?
    )
  end

  # A generated wrapper forwards every optional slot, so an unfilled one still
  # arrives as a one-entry list whose rendered output is blank. Treat blank
  # output as absent so the wrappers around the slots are skipped.
  defp present?(nil), do: false

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end

  # An explicit boolean wins; otherwise derive the check from the value, like
  # `Phoenix.HTML.Form.normalize_value/2` does for a checkbox input.
  defp checked?(assigns) do
    case Map.fetch(assigns, :checked) do
      {:ok, checked} when not is_nil(checked) -> checked
      _ -> Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
    end
  end
end
