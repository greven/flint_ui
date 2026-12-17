defmodule FlintUI.Base.NumberInput do
  @moduledoc """
  Renders a numeric field with increment and decrement controls, bounds, and
  optional stepper modifiers.

  A number input edits a numeric value without giving up the field conventions
  the rest of FlintUI follows. The control is a text input with
  `role="spinbutton"`, so the browser keeps focus, selection, and mobile
  keyboards, while a small hook owns stepping, clamping, and the ARIA value. The
  text-based control is deliberate: it leaves room for locale-aware formatting,
  which a native `input[type="number"]` cannot display. For the native control
  without the extra behavior, use `FlintUI.input` with `type="number"`.

      <.number_input name="quantity" label="Quantity" value="1" min="1" max="10" />

  `controls` decides where the steppers sit:

    * `both` (the default) puts a decrement button at the start and an increment
      button at the end.
    * `start` puts one vertical increment/decrement split at the start.
    * `end` puts the split at the end.
    * `none` hides the steppers. The arrow keys still step the value.

  Without the `FlintUI.NumberInput` hook the field still types and submits, but
  the steppers, arrow keys, clamping, and select-on-focus do nothing.

  ## Value and bounds

  `value` accepts a number, a `Decimal`, or a string. The input submits the raw
  value under `name`, not the formatted display, so an enclosing form receives a
  plain numeric string. `min`, `max`, and `step` bound the value and drive the
  steppers; `step` also sets the decimal precision used when a value is rounded
  on blur. With `format="currency"` and decimals allowed, `step` defaults to the
  currency's minor unit and blur always rounds to that unit. A value typed
  outside the bounds is kept until blur, then clamped; the server remains the
  source of truth for validation.

  An empty field starts stepping at `min`, or `0` when no minimum is set.
  `allow_negative` defaults to `true`; set it to `false` to reject a minus sign
  and floor the effective minimum at `0`. `allow_decimal` defaults to `true`;
  set it to `false` for an integer field.

  ## Modifier stepping

  `Shift` steps by `large_step` and `Alt` steps by `small_step` while an arrow
  key or a stepper button is used. Defaults are `step * 10` and `step / 10`.
  `PageUp` and `PageDown` always take the large step, and `Home` and `End` jump
  to the bounds.

  ## Prefix and suffix

  `prefix` and `suffix` render text immediately around the value, such as a
  unit. They are decorative and are never submitted; the value stays a plain
  number. Both are hidden from assistive technology and folded into the
  control's `aria-valuetext`. For money, prefer `format="currency"`, which
  includes the currency label in the formatted value.

  ## Formatting

  `format` displays the value through the same formatter as `FlintUI.number`.
  `decimal` groups the number; `currency` also adds the currency label and
  requires `currency` as an ISO 4217 code. `locale`, `currency_display`, and
  `use_grouping` select the presentation.

      <.number_input name="price" value={12.5} format="currency" currency="USD" />

  The form still submits the plain value: the hook keeps the raw control
  hidden, shows the formatted value while the field is not focused, and
  switches to an editable localized number on focus. Without the hook the
  field renders the raw value.

  The built-in formatter is English and ignores `locale`; configure
  `:flint_ui, :number` for another locale and set `locale` so the hook's browser
  formatting agrees. The hook formats with `Intl.NumberFormat`, so a custom
  server formatter is not used while editing.

  ## Affixes and icons

  The `:start` and `:end` slots add rich content at the edges of the control
  box, before the steppers, such as a currency icon or a clear button. Use the
  `:increment_icon` and `:decrement_icon` slots to replace the default stepper
  icons; the default is a plus/minus in `both` mode and a chevron in the split
  modes.

      <.number_input name="amount" label="Amount">
        <:start><FlintUI.icon name="lucide-wallet" /></:start>
        <:increment_icon><FlintUI.icon name="lucide-arrow-up" /></:increment_icon>
      </.number_input>

  ## Label, sublabel, hint, description, and help

  `label` names the control through `for`, `sublabel` adds a short muted
  qualifier, and `hint` adds a short muted note at the end of that label row.
  `description` renders explanatory text between the label and the control, and
  `help` renders supporting text below it. The description, help, and every
  error are linked with `aria-describedby`; the label row is announced with the
  control. Pass a
  `Phoenix.HTML.FormField` and the `id`, `name`, `value`, and errors are derived
  from it; errors only show after the field has been used.

  ## Accessibility and keyboard

  The input exposes `role="spinbutton"` with `aria-valuemin`, `aria-valuemax`,
  `aria-valuenow`, and `aria-valuetext`. With `format` set, `aria-valuetext`
  carries the formatted value. The stepper buttons are named and point at the
  input with `aria-controls`; they stay out of the tab order, so the field is one
  tab stop. `disabled` disables the input and the steppers; `readonly` keeps the
  value selectable and submitted but stops editing and stepping.

  - `Tab` - moves focus into and out of the field.
  - `ArrowUp` / `ArrowDown` - step by `step`.
  - `Shift + Arrow` / `PageUp` / `PageDown` - step by `large_step`.
  - `Alt + Arrow` - step by `small_step`.
  - `Home` / `End` - jump to `min` / `max`.
  - `Enter` - submits the enclosing form.
  """

  use FlintUI.Component

  alias FlintUI.Field
  alias FlintUI.Format.Number, as: NumberFormat

  @controls ~w(none start end both)
  @formats %{"decimal" => :decimal, "currency" => :currency}
  @currency_displays %{
    "symbol" => :symbol,
    "code" => :code,
    "name" => :name,
    "narrow_symbol" => :narrow_symbol
  }
  @default_step 1
  @default_increment_label "Increase"
  @default_decrement_label "Decrease"

  @impl true
  def meta do
    %Meta{
      name: :number_input,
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
          value: "number_input",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the field root."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description:
            "The hook id, derived from the control id. The hook keeps the steppers, ARIA value, and bounds in step."
        },
        %Meta.PartAttr{
          name: "phx-hook",
          value: "FlintUI.NumberInput",
          description:
            "The JS hook that steps, clamps, formats the ARIA value, and updates the stepper states."
        },
        %Meta.PartAttr{
          name: "[data-controls]",
          value: "none | start | end | both",
          description: "Where the stepper controls render."
        },
        %Meta.PartAttr{
          name: "[data-min]",
          value: "number",
          description:
            "The effective minimum, including the floor `allow_negative={false}` imposes. Read by the hook."
        },
        %Meta.PartAttr{
          name: "[data-max]",
          value: "number",
          description: "The maximum, read by the hook."
        },
        %Meta.PartAttr{
          name: "[data-step]",
          value: "number",
          description:
            "The step, including its decimal precision, read by the hook. Defaults to the currency's minor unit when `format` is `currency`."
        },
        %Meta.PartAttr{
          name: "[data-large-step]",
          value: "number",
          description: "The Shift step, when the caller overrides it."
        },
        %Meta.PartAttr{
          name: "[data-small-step]",
          value: "number",
          description: "The Alt step, when the caller overrides it."
        },
        %Meta.PartAttr{
          name: "[data-allow-negative]",
          value: "boolean",
          description: "Present when negative values are allowed."
        },
        %Meta.PartAttr{
          name: "[data-allow-decimal]",
          value: "boolean",
          description: "Present when decimal values are allowed."
        },
        %Meta.PartAttr{
          name: "[data-select-on-focus]",
          value: "boolean",
          description: "Present when the value is selected when the input gains focus."
        },
        %Meta.PartAttr{
          name: "[data-format]",
          value: "decimal | currency",
          description: "The display format read by the hook. Omitted when no format is set."
        },
        %Meta.PartAttr{
          name: "[data-currency]",
          value: "string",
          description: "The ISO currency code, when `format` is `currency`."
        },
        %Meta.PartAttr{
          name: "[data-currency-display]",
          value: "symbol | code | name | narrow_symbol",
          description: "The currency label display, when `format` is `currency`."
        },
        %Meta.PartAttr{
          name: "[data-use-grouping]",
          value: ~s("false"),
          description: "Present when thousands grouping is off."
        },
        %Meta.PartAttr{
          name: "[data-locale]",
          value: "string",
          description: "The locale, when one is set and a format is active."
        },
        %Meta.PartAttr{
          name: "[data-disabled]",
          value: "boolean",
          description: "Present when the input and steppers are disabled."
        },
        %Meta.PartAttr{
          name: "[data-readonly]",
          value: "boolean",
          description: "Present when the value is read-only."
        },
        %Meta.PartAttr{
          name: "[data-required]",
          value: "boolean",
          description: "Present when the field is required."
        },
        %Meta.PartAttr{
          name: "[data-invalid]",
          value: "boolean",
          description: "Present when the field has at least one error."
        },
        %Meta.PartAttr{
          name: "[data-empty]",
          value: "boolean",
          description: "Present when the field has no value."
        },
        %Meta.PartAttr{
          name: "[data-at-min]",
          value: "boolean",
          description: "Present when the value is at the minimum. Managed by the hook."
        },
        %Meta.PartAttr{
          name: "[data-at-max]",
          value: "boolean",
          description: "Present when the value is at the maximum. Managed by the hook."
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
          description: "The field label. It names the control through `for`."
        },
        %Meta.PartAttr{
          name: "for",
          value: "string",
          description: "The control id."
        }
      ],
      label_text: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "label_text",
          description: "The label text, styled by the field primitive."
        }
      ],
      sublabel: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "sublabel",
          description: "A short muted qualifier shown beside the label text."
        }
      ],
      hint: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "hint",
          description:
            "Hint text shown inline after the label and sublabel. It stays inside the label, so it is announced with the control's name."
        }
      ],
      description: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "description",
          description:
            "Explanatory text shown between the label and the control and exposed through `aria-describedby`."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The description id, derived from the control id."
        }
      ],
      box: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "box",
          description: "The bordered control surface. It holds the affixes, steppers, and input."
        },
        %Meta.PartAttr{
          name: "[data-field-control]",
          value: "boolean",
          description:
            "Opts the box into the shared field primitive when the styled wrapper adds `data-field`."
        }
      ],
      start: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "start",
          description:
            "Content at the start of the box, before the steppers. It sits inside the control, so keep it presentational."
        }
      ],
      controls: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "controls",
          description:
            "A stepper group. `data-position` marks the start or end side and `data-split` marks the vertical split."
        },
        %Meta.PartAttr{
          name: "[data-position]",
          value: "start | end",
          description: "The side of the box the group occupies."
        },
        %Meta.PartAttr{
          name: "[data-split]",
          value: "boolean",
          description: "Present on a vertical increment/decrement split."
        }
      ],
      increment: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "increment",
          description: "The increment button."
        },
        %Meta.PartAttr{
          name: "type",
          value: ~s("button"),
          description: "Prevents the button from submitting an enclosing form."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible name, from `increment_label`."
        },
        %Meta.PartAttr{
          name: "aria-controls",
          value: "string",
          description: "The control id the button steps."
        },
        %Meta.PartAttr{
          name: "tabindex",
          value: ~s("-1"),
          description: "Keeps the stepper out of the tab order; the input is the single tab stop."
        },
        %Meta.PartAttr{
          name: "disabled",
          value: "boolean",
          description:
            "Present when the field is disabled, read-only, or the value is at the maximum."
        }
      ],
      decrement: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "decrement",
          description: "The decrement button."
        },
        %Meta.PartAttr{
          name: "type",
          value: ~s("button"),
          description: "Prevents the button from submitting an enclosing form."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible name, from `decrement_label`."
        },
        %Meta.PartAttr{
          name: "aria-controls",
          value: "string",
          description: "The control id the button steps."
        },
        %Meta.PartAttr{
          name: "tabindex",
          value: ~s("-1"),
          description: "Keeps the stepper out of the tab order; the input is the single tab stop."
        },
        %Meta.PartAttr{
          name: "disabled",
          value: "boolean",
          description:
            "Present when the field is disabled, read-only, or the value is at the minimum."
        }
      ],
      prefix: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "prefix",
          description: "The decorative prefix text immediately before the value."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: ~s("true"),
          description: "The text is folded into the control's `aria-valuetext` instead."
        }
      ],
      control: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "control",
          description:
            "The native text input that carries the field's HTML and LiveView attributes."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The control id, derived from `field` or generated."
        },
        %Meta.PartAttr{
          name: "name",
          value: "string",
          description: "The form parameter name."
        },
        %Meta.PartAttr{
          name: "type",
          value: ~s("text"),
          description:
            "The text control keeps the raw value while leaving room for formatted display."
        },
        %Meta.PartAttr{
          name: "inputmode",
          value: "decimal | numeric",
          description: "`decimal` by default, or `numeric` when decimals are disabled."
        },
        %Meta.PartAttr{
          name: "role",
          value: ~s("spinbutton"),
          description: "Exposes the field as a spinbutton with its own value range."
        },
        %Meta.PartAttr{
          name: "aria-valuemin",
          value: "number",
          description: "The effective minimum, when one is set."
        },
        %Meta.PartAttr{
          name: "aria-valuemax",
          value: "number",
          description: "The maximum, when one is set."
        },
        %Meta.PartAttr{
          name: "aria-valuenow",
          value: "number",
          description: "The parsed value, omitted while the field is empty or mid-edit."
        },
        %Meta.PartAttr{
          name: "aria-valuetext",
          value: "string",
          description: "The value with its prefix and suffix, when either is present."
        },
        %Meta.PartAttr{
          name: "aria-describedby",
          value: "string",
          description:
            "The description, help, and error ids, appended to a caller-supplied value."
        },
        %Meta.PartAttr{
          name: "aria-invalid",
          value: ~s("true"),
          description: "Set when the field has errors."
        }
      ],
      raw: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "raw",
          description:
            "The hidden raw input rendered when a format is set. The hook moves `name` here so the form submits the plain value while the visible control shows the formatted text."
        },
        %Meta.PartAttr{
          name: "type",
          value: ~s("hidden"),
          description: "The raw value input is hidden."
        }
      ],
      suffix: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "suffix",
          description: "The decorative suffix text immediately after the value."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: ~s("true"),
          description: "The text is folded into the control's `aria-valuetext` instead."
        }
      ],
      end: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "end",
          description:
            "Content at the end of the box, before the steppers. It sits inside the control, so keep it presentational."
        }
      ],
      help: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "help",
          description: "Help text shown below the control and exposed through `aria-describedby`."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The help id, derived from the control id."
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
          description: "The error id, derived from the control id and the message index."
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
          value: ~s("true"),
          description: "The icon is decorative; the error text carries the message."
        }
      ]
    ]
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{keys: "Tab", description: "Moves focus into and out of the field."},
      %Meta.Keyboard{keys: "ArrowUp / ArrowDown", description: "Steps the value by `step`."},
      %Meta.Keyboard{
        keys: "Shift + ArrowUp / Shift + ArrowDown",
        description: "Steps the value by `large_step`, which defaults to `step * 10`."
      },
      %Meta.Keyboard{
        keys: "Alt + ArrowUp / Alt + ArrowDown",
        description: "Steps the value by `small_step`, which defaults to `step / 10`."
      },
      %Meta.Keyboard{
        keys: "PageUp / PageDown",
        description: "Steps the value by the large step."
      },
      %Meta.Keyboard{
        keys: "Home / End",
        description: "Jumps to the minimum or the maximum."
      },
      %Meta.Keyboard{keys: "Enter", description: "Submits the enclosing form."}
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "disabled",
        description: "The input and steppers are disabled.",
        selector: ~s([data-element="number_input"][data-disabled])
      },
      %Meta.State{
        name: "readonly",
        description: "The value is read-only and the steppers are disabled.",
        selector: ~s([data-element="number_input"][data-readonly])
      },
      %Meta.State{
        name: "invalid",
        description: "The field has at least one error.",
        selector: ~s([data-element="number_input"][data-invalid])
      },
      %Meta.State{
        name: "required",
        description: "The field is required.",
        selector: ~s([data-element="number_input"][data-required])
      },
      %Meta.State{
        name: "empty",
        description: "The field has no value.",
        selector: ~s([data-element="number_input"][data-empty])
      },
      %Meta.State{
        name: "at-min",
        description: "The value is at the effective minimum. Managed by the hook.",
        selector: ~s([data-element="number_input"][data-at-min])
      },
      %Meta.State{
        name: "at-max",
        description: "The value is at the maximum. Managed by the hook.",
        selector: ~s([data-element="number_input"][data-at-max])
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    resolved = resolve(assigns)
    settings = settings(assigns)
    invalid? = resolved.errors != []

    %{
      root: %{
        "id" => resolved.root_id,
        "phx-hook" => "FlintUI.NumberInput",
        "data-element" => "number_input",
        "data-part" => "root",
        "data-controls" => settings.controls,
        "data-min" => number_string(settings.min),
        "data-max" => number_string(settings.max),
        "data-step" => settings.step_string,
        "data-large-step" => settings.large_step_string,
        "data-small-step" => settings.small_step_string,
        "data-allow-negative" => settings.allow_negative,
        "data-allow-decimal" => settings.allow_decimal,
        "data-select-on-focus" => settings.select_on_focus,
        "data-format" => settings.format && Atom.to_string(settings.format.format),
        "data-currency" => settings.format && settings.format.currency,
        "data-currency-display" =>
          settings.format && settings.format.currency &&
            Atom.to_string(settings.format.currency_display),
        "data-use-grouping" =>
          if(settings.format && not settings.format.use_grouping, do: "false"),
        "data-locale" => settings.format && settings.format.locale,
        "data-disabled" => settings.disabled,
        "data-readonly" => settings.readonly,
        "data-required" => settings.required,
        "data-invalid" => invalid?,
        "data-empty" => resolved.value == "",
        "data-at-min" => at_min?(resolved.value, settings),
        "data-at-max" => at_max?(resolved.value, settings)
      },
      label_group: %{
        "data-part" => "label_group"
      },
      label: %{
        "data-part" => "label",
        "for" => resolved.id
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
      description: %{
        "data-part" => "description",
        "id" => Field.description_id(resolved.id, Map.get(assigns, :description))
      },
      box: %{
        "data-part" => "box",
        "data-field-control" => true
      },
      start:
        slot_class(
          %{
            "data-part" => "start"
          },
          assigns,
          :start
        ),
      controls: %{
        "data-part" => "controls"
      },
      increment: %{
        "data-part" => "increment",
        "type" => "button",
        "aria-label" => increment_label(assigns),
        "aria-controls" => resolved.id,
        "tabindex" => "-1"
      },
      decrement: %{
        "data-part" => "decrement",
        "type" => "button",
        "aria-label" => decrement_label(assigns),
        "aria-controls" => resolved.id,
        "tabindex" => "-1"
      },
      prefix: %{
        "data-part" => "prefix",
        "aria-hidden" => "true"
      },
      control: %{
        "data-part" => "control"
      },
      raw: %{
        "data-part" => "raw"
      },
      suffix: %{
        "data-part" => "suffix",
        "aria-hidden" => "true"
      },
      end:
        slot_class(
          %{
            "data-part" => "end"
          },
          assigns,
          :end
        ),
      help: %{
        "data-part" => "help",
        "id" => Field.help_id(resolved.id, Map.get(assigns, :help))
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

  attr :flint_parts, :map, default: nil, doc: false

  # The styled wrapper puts its presentational hooks and the raw color inputs on
  # the field root while the caller's global attributes stay on the input. This
  # connector is internal.
  attr :root_attrs, :map, default: %{}, doc: false

  attr :id, :any, default: nil, doc: "The control id. Derived from `field` when omitted."

  attr :name, :any, doc: "The form parameter name. Derived from `field` when omitted."

  attr :value, :any,
    doc:
      "The current value, as a number, a `Decimal`, or a string. Derived from `field` when omitted."

  attr :field, Phoenix.HTML.FormField,
    doc: "A form field struct retrieved from the form, for example `@form[:quantity]`."

  attr :label, :string, default: nil, doc: "The field label."

  attr :sublabel, :string,
    default: nil,
    doc: "A short qualifier shown beside the label, such as `Optional` or `Required`."

  attr :description, :string,
    default: nil,
    doc:
      "Explanatory text shown between the label and the control and linked with `aria-describedby`."

  attr :hint, :string,
    default: nil,
    doc:
      "Hint text shown inline after the label and sublabel, at the end of the label row. It is announced with the control's name."

  attr :help, :string,
    default: nil,
    doc: "Supporting text shown below the control and linked with `aria-describedby`."

  attr :errors, :list,
    default: [],
    doc:
      "Error messages, as translated strings or raw `{message, options}` tuples. A field's own errors are used when `field` is given."

  attr :min, :any,
    default: nil,
    doc: "The smallest allowed value. Defaults to none."

  attr :max, :any,
    default: nil,
    doc: "The largest allowed value. Defaults to none."

  attr :step, :any,
    default: nil,
    doc:
      "The amount added or removed by a step. Also sets the decimal precision used on blur. Defaults to `1`, or the currency's minor unit when `format` is `currency` and decimals are allowed."

  attr :large_step, :any,
    default: nil,
    doc: "The Shift step. Defaults to `step * 10`."

  attr :small_step, :any,
    default: nil,
    doc: "The Alt step. Defaults to `step / 10`."

  attr :controls, :string,
    default: "both",
    values: @controls,
    doc: "Where the stepper controls render."

  attr :prefix, :string,
    default: nil,
    doc:
      "Decorative text shown immediately before the value. It is not submitted; the value stays a plain number. For money, prefer `format=\"currency\"`."

  attr :suffix, :string,
    default: nil,
    doc:
      "Decorative text shown immediately after the value. It is not submitted; the value stays a plain number."

  attr :format, :string,
    default: nil,
    values: [nil, "decimal", "currency"],
    doc:
      "How the value is displayed when the field is not focused. `decimal` groups and localizes the number; `currency` also adds the currency label. Omit to display the raw value."

  attr :currency, :string,
    default: nil,
    doc: "The ISO 4217 currency code, required when `format` is `currency`."

  attr :currency_display, :string,
    default: "symbol",
    values: ~w(symbol code name narrow_symbol),
    doc: "How the currency is labelled when `format` is `currency`."

  attr :use_grouping, :boolean,
    default: true,
    doc: "Whether thousands are grouped when a format is set."

  attr :locale, :string,
    default: nil,
    doc:
      "The locale passed to the formatter and used by the hook while editing. The built-in server formatter is English and ignores it."

  attr :select_on_focus, :boolean,
    default: false,
    doc: "Whether to select the entire value when the input receives focus."

  attr :allow_negative, :boolean,
    default: true,
    doc:
      "Whether negative values are allowed. When `false`, the minus sign is rejected and the effective minimum is `0`."

  attr :allow_decimal, :boolean,
    default: true,
    doc:
      "Whether decimal values are allowed. When `false`, the decimal point is rejected and values round to integers."

  attr :increment_label, :string,
    default: @default_increment_label,
    doc: "The accessible name of the increment button."

  attr :decrement_label, :string,
    default: @default_decrement_label,
    doc: "The accessible name of the decrement button."

  attr :placeholder, :string,
    default: nil,
    doc: "The placeholder text shown while the field is empty."

  attr :disabled, :boolean,
    default: false,
    doc: "Whether the input and the steppers are disabled."

  attr :readonly, :boolean,
    default: false,
    doc: "Whether the value is read-only. A read-only value is still submitted."

  attr :required, :boolean,
    default: false,
    doc: "Whether the field must have a value before the form can be submitted."

  attr :class, :any, default: nil, doc: "Additional classes for the native input."

  attr :rest, :global,
    include:
      ~w(autocomplete autofocus enterkeyhint form inputmode maxlength minlength pattern tabindex),
    doc: "Additional HTML and LiveView attributes, rendered on the native input."

  slot :start,
    doc: "Content at the start of the control box, before the steppers. Keep it presentational." do
    attr :class, :any, doc: "Additional classes for the start wrapper."
  end

  slot :end,
    doc: "Content at the end of the control box, before the steppers. Keep it presentational." do
    attr :class, :any, doc: "Additional classes for the end wrapper."
  end

  slot :increment_icon,
    doc:
      "Replaces the default increment icon. The default is a plus in `both` mode and a chevron in the split modes."

  slot :decrement_icon,
    doc:
      "Replaces the default decrement icon. The default is a minus in `both` mode and a chevron in the split modes."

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
    <div {@flint_parts[:root]} {@root_attrs}>
      <div
        :if={
          Field.present?(@label) or Field.present?(@sublabel) or Field.present?(@hint) or
            Field.present?(@description)
        }
        {@flint_parts[:label_group]}
      >
        <label
          :if={Field.present?(@label) or Field.present?(@sublabel) or Field.present?(@hint)}
          {@flint_parts[:label]}
        >
          <span {@flint_parts[:label_text]}>
            <span :if={Field.present?(@label)}>{@label}</span>
            <span :if={Field.present?(@sublabel)} {@flint_parts[:sublabel]}>{@sublabel}</span>
            <span :if={Field.present?(@hint)} {@flint_parts[:hint]}>{@hint}</span>
          </span>
        </label>
        <p :if={@description} id={@description_id} {@flint_parts[:description]}>{@description}</p>
      </div>
      <div {@flint_parts[:box]}>
        <span :if={present?(render_slot(@start_slot))} {@flint_parts[:start]}>{render_slot(
          @start_slot
        )}</span>
        <.step_controls
          :if={@controls in ["both", "start"]}
          position="start"
          split={@controls == "start"}
          increment_at_end={false}
          id={@id}
          disabled={@disabled}
          readonly={@readonly}
          increment_disabled={@increment_disabled}
          decrement_disabled={@decrement_disabled}
          increment_label={@increment_label}
          decrement_label={@decrement_label}
          increment_path={@increment_path}
          decrement_path={@decrement_path}
          increment_icon={@increment_icon}
          decrement_icon={@decrement_icon}
        />
        <span :if={@prefix} {@flint_parts[:prefix]}>{@prefix}</span>
        <input
          {@flint_parts[:control]}
          {@control_rest}
          id={@id}
          name={@name}
          type="text"
          value={@value}
          inputmode={@input_mode}
          role="spinbutton"
          placeholder={@placeholder}
          min={@min_attr}
          max={@max_attr}
          step={@step_attr}
          disabled={@disabled}
          readonly={@readonly}
          required={@required}
          aria-valuemin={@aria_valuemin}
          aria-valuemax={@aria_valuemax}
          aria-valuenow={@aria_valuenow}
          aria-valuetext={@aria_valuetext}
          aria-describedby={@described_by}
          aria-invalid={@invalid && "true"}
          aria-required={@required && "true"}
          spellcheck="false"
          autocapitalize="off"
        />
        <input
          :if={@formatting}
          {@flint_parts[:raw]}
          type="hidden"
          value={@value}
          disabled={@disabled}
        />
        <span :if={@suffix} {@flint_parts[:suffix]}>{@suffix}</span>
        <span :if={present?(render_slot(@end_slot))} {@flint_parts[:end]}>{render_slot(@end_slot)}</span>
        <.step_controls
          :if={@controls in ["both", "end"]}
          position="end"
          split={@controls == "end"}
          increment_at_end={true}
          id={@id}
          disabled={@disabled}
          readonly={@readonly}
          increment_disabled={@increment_disabled}
          decrement_disabled={@decrement_disabled}
          increment_label={@increment_label}
          decrement_label={@decrement_label}
          increment_path={@increment_path}
          decrement_path={@decrement_path}
          increment_icon={@increment_icon}
          decrement_icon={@decrement_icon}
        />
      </div>
      <p :if={@help} id={@help_id} {@flint_parts[:help]}>{@help}</p>
      <p
        :for={{message, index} <- Enum.with_index(@errors, 1)}
        id={Field.error_id(@id, index)}
        {@flint_parts[:error]}
      >
        <Field.error_icon attrs={@flint_parts[:error_icon]} />
        {message}
      </p>
    </div>
    """
  end

  defp step_controls(assigns) do
    ~H"""
    <div data-part="controls" data-position={@position} data-split={@split}>
      <button
        :if={@split or @increment_at_end}
        data-part="increment"
        type="button"
        aria-label={@increment_label}
        aria-controls={@id}
        tabindex="-1"
        disabled={@increment_disabled}
      >
        <span aria-hidden="true">
          {render_slot(@increment_icon)}
          <svg :if={@increment_icon == []} viewBox="0 0 24 24" width="16" height="16" fill="none">
            <path
              d={@increment_path}
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            />
          </svg>
        </span>
      </button>
      <button
        :if={@split or not @increment_at_end}
        data-part="decrement"
        type="button"
        aria-label={@decrement_label}
        aria-controls={@id}
        tabindex="-1"
        disabled={@decrement_disabled}
      >
        <span aria-hidden="true">
          {render_slot(@decrement_icon)}
          <svg :if={@decrement_icon == []} viewBox="0 0 24 24" width="16" height="16" fill="none">
            <path
              d={@decrement_path}
              stroke="currentColor"
              stroke-width="2"
              stroke-linecap="round"
              stroke-linejoin="round"
            />
          </svg>
        </span>
      </button>
    </div>
    """
  end

  defp prepare(assigns) do
    id = parts_control_id(assigns) || control_id(assigns)
    resolved = resolve(assigns, id)
    settings = settings(assigns)
    errors = resolved.errors
    invalid? = errors != []
    id = resolved.id
    value = resolved.value
    rest = Map.get(assigns, :rest, %{})

    description_id = Field.description_id(id, Map.get(assigns, :description))
    help_id = Field.help_id(id, Map.get(assigns, :help))

    described_by =
      rest
      |> Field.described_by([description_id, help_id, Field.error_ids(id, errors)])
      |> blank_to_nil()

    control_rest =
      rest
      |> Map.drop([
        :"aria-describedby",
        "aria-describedby",
        :"aria-invalid",
        "aria-invalid",
        :inputmode,
        "inputmode"
      ])
      |> Field.put_present(:class, Map.get(assigns, :class))

    value_number = parse_number(value)
    formatted = formatted_value(value, settings)
    at_min = at_min?(value, settings)
    at_max = at_max?(value, settings)
    split? = settings.controls in ["start", "end"]

    assign(assigns,
      id: id,
      name: Map.get(assigns, :name),
      value: value,
      errors: errors,
      invalid: invalid?,
      description_id: description_id,
      help_id: help_id,
      described_by: described_by,
      control_rest: control_rest,
      prefix: Map.get(assigns, :prefix),
      suffix: Map.get(assigns, :suffix),
      controls: settings.controls,
      disabled: settings.disabled,
      readonly: settings.readonly,
      required: settings.required,
      placeholder: Map.get(assigns, :placeholder),
      increment_label: increment_label(assigns),
      decrement_label: decrement_label(assigns),
      increment_icon: slot_assign(assigns, :increment_icon),
      decrement_icon: slot_assign(assigns, :decrement_icon),
      start_slot: Map.get(assigns, :start),
      end_slot: Map.get(assigns, :end),
      increment_path: if(split?, do: "m6 15 6-6 6 6", else: "M12 5v14M5 12h14"),
      decrement_path: if(split?, do: "m6 9 6 6 6-6", else: "M5 12h14"),
      input_mode: input_mode(assigns, settings),
      min_attr: number_string(settings.min),
      max_attr: number_string(settings.max),
      step_attr: settings.step_string,
      aria_valuemin: number_string(settings.min),
      aria_valuemax: number_string(settings.max),
      aria_valuenow: value_number && number_string(value_number),
      aria_valuetext: value_text(value, assigns, formatted),
      formatting: not is_nil(settings.format),
      increment_disabled: settings.disabled or settings.readonly or at_max,
      decrement_disabled: settings.disabled or settings.readonly or at_min
    )
  end

  defp resolve(assigns), do: resolve(assigns, control_id(assigns))

  defp resolve(assigns, id) do
    value = normalize_value(raw_value(assigns))

    %{
      id: id,
      root_id: "#{id}-number-input",
      value: value,
      errors: field_errors(assigns)
    }
  end

  # `build_attrs/1` generates the id before `render/1`, so the render path reads
  # it back from the root part instead of generating a second, different id.
  defp parts_control_id(assigns) do
    case get_in(assigns, [:flint_parts, :root, "id"]) do
      root_id when is_binary(root_id) -> String.replace_suffix(root_id, "-number-input", "")
      _ -> nil
    end
  end

  defp settings(assigns) do
    min = number_attr!(assigns, :min)
    max = number_attr!(assigns, :max)
    allow_negative = Map.get(assigns, :allow_negative, true)
    allow_decimal = Map.get(assigns, :allow_decimal, true)
    format = format!(Map.get(assigns, :format))
    format = format && resolve_format!(assigns, format)
    currency_digits = currency_digits(format)

    default_step =
      if format && format.format == :currency && allow_decimal && currency_digits != nil do
        minor_step_string(currency_digits)
      else
        to_string(@default_step)
      end

    step_string = number_source(assigns, :step) || default_step
    step = parse_number!(step_string, :step)
    large_step_string = number_source(assigns, :large_step)
    small_step_string = number_source(assigns, :small_step)
    large_step = large_step_string && parse_number!(large_step_string, :large_step)
    small_step = small_step_string && parse_number!(small_step_string, :small_step)

    if step <= 0 do
      raise ArgumentError, "expected step to be a positive number, got: #{inspect(step_string)}"
    end

    if is_number(min) and is_number(max) and min > max do
      raise ArgumentError,
            "expected min to be less than or equal to max, got: #{inspect(min)} > #{inspect(max)}"
    end

    if is_number(large_step) and large_step <= 0 do
      raise ArgumentError,
            "expected large_step to be a positive number, got: #{inspect(large_step_string)}"
    end

    if is_number(small_step) and small_step <= 0 do
      raise ArgumentError,
            "expected small_step to be a positive number, got: #{inspect(small_step_string)}"
    end

    if not allow_decimal and not integer?(step) do
      raise ArgumentError,
            "expected an integer step when allow_decimal is false, got: #{inspect(step_string)}"
    end

    if not allow_decimal and is_number(large_step) and not integer?(large_step) do
      raise ArgumentError,
            "expected an integer large_step when allow_decimal is false, got: #{inspect(large_step_string)}"
    end

    if not allow_decimal and is_number(small_step) and not integer?(small_step) do
      raise ArgumentError,
            "expected an integer small_step when allow_decimal is false, got: #{inspect(small_step_string)}"
    end

    if format && format.format == :currency && allow_decimal do
      validate_currency_step_precision!(:step, step_string, format.currency, currency_digits)

      validate_currency_step_precision!(
        :large_step,
        large_step_string,
        format.currency,
        currency_digits
      )

      validate_currency_step_precision!(
        :small_step,
        small_step_string,
        format.currency,
        currency_digits
      )
    end

    effective_min =
      if not allow_negative and (is_nil(min) or min < 0), do: 0, else: min

    %{
      controls: Map.get(assigns, :controls, "both"),
      format: format,
      min: effective_min,
      max: max,
      step: step,
      step_string: step_string,
      large_step: large_step,
      large_step_string: large_step_string,
      small_step: small_step,
      small_step_string: small_step_string,
      allow_negative: allow_negative,
      allow_decimal: allow_decimal,
      select_on_focus: Map.get(assigns, :select_on_focus, false),
      disabled: Map.get(assigns, :disabled, false),
      readonly: Map.get(assigns, :readonly, false),
      required: Map.get(assigns, :required, false)
    }
  end

  defp format!(nil), do: nil
  defp format!(""), do: nil

  defp format!(value) do
    case Map.fetch(@formats, value) do
      {:ok, format} ->
        format

      :error ->
        raise ArgumentError,
              "expected format to be one of #{inspect(Map.keys(@formats) |> Enum.sort())}, " <>
                "got: #{inspect(value)}"
    end
  end

  defp resolve_format!(assigns, format) do
    NumberFormat.resolve!(0,
      format: format,
      currency: Map.get(assigns, :currency),
      currency_display: currency_display!(Map.get(assigns, :currency_display, "symbol")),
      use_grouping: Map.get(assigns, :use_grouping, true),
      locale: Map.get(assigns, :locale)
    )
  end

  defp currency_display!(nil), do: :symbol

  defp currency_display!(value) do
    case Map.fetch(@currency_displays, value) do
      {:ok, display} ->
        display

      :error ->
        raise ArgumentError,
              "expected currency_display to be one of " <>
                "#{inspect(Map.keys(@currency_displays) |> Enum.sort())}, " <>
                "got: #{inspect(value)}"
    end
  end

  defp currency_digits(%{format: :currency, currency: currency}) do
    NumberFormat.currency_fraction_digits(currency)
  end

  defp currency_digits(_format), do: nil

  defp minor_step_string(0), do: "1"

  defp minor_step_string(digits) do
    "0." <> String.duplicate("0", digits - 1) <> "1"
  end

  defp validate_currency_step_precision!(_key, nil, _currency, _digits), do: :ok

  defp validate_currency_step_precision!(key, source, currency, digits) do
    if decimal_places(source) > digits do
      raise ArgumentError,
            "expected #{key} to have at most #{digits} decimal places for currency " <>
              "#{currency}, got: #{inspect(source)}"
    end
  end

  defp decimal_places(source) do
    {mantissa, exponent} =
      case String.split(String.downcase(source), "e", parts: 2) do
        [mantissa, exponent] -> {mantissa, String.to_integer(exponent)}
        [mantissa] -> {mantissa, 0}
      end

    fraction =
      case String.split(mantissa, ".", parts: 2) do
        [_integer, fraction] -> String.length(fraction)
        _ -> 0
      end

    max(0, fraction - exponent)
  end

  defp control_id(assigns) do
    case Map.get(assigns, :id) do
      id when is_binary(id) and id != "" ->
        id

      _ ->
        case Map.get(assigns, :field) do
          %Phoenix.HTML.FormField{id: id} when is_binary(id) and id != "" -> id
          _ -> FlintUI.API.use_id("fl-number-input")
        end
    end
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

  defp normalize_value(nil), do: ""
  defp normalize_value(value), do: to_string(value)

  defp field_errors(%{field: %Phoenix.HTML.FormField{} = field}) do
    if Phoenix.Component.used_input?(field), do: Field.translate_errors(field.errors), else: []
  end

  defp field_errors(assigns), do: Field.translate_errors(Map.get(assigns, :errors) || [])

  defp number_attr!(assigns, key) do
    case number_source(assigns, key) do
      nil -> nil
      source -> parse_number!(source, key)
    end
  end

  defp number_source(assigns, key) do
    case Map.get(assigns, key) do
      nil -> nil
      value when is_binary(value) -> String.trim(value)
      value when is_number(value) -> to_string(value)
      value -> raise ArgumentError, "expected #{key} to be a number, got: #{inspect(value)}"
    end
  end

  defp parse_number!(source, key) do
    case Float.parse(source) do
      {number, ""} -> number
      _ -> raise ArgumentError, "expected #{key} to be a number, got: #{inspect(source)}"
    end
  end

  defp parse_number(value) when is_binary(value) do
    case Float.parse(value) do
      {number, ""} -> number
      _ -> nil
    end
  end

  defp parse_number(_value), do: nil

  defp integer?(number) when is_integer(number), do: true
  defp integer?(number) when is_float(number), do: number == trunc(number)
  defp integer?(_number), do: false

  defp number_string(nil), do: nil
  defp number_string(number) when is_integer(number), do: Integer.to_string(number)

  defp number_string(number) when is_float(number) do
    if number == trunc(number) do
      Integer.to_string(trunc(number))
    else
      Float.to_string(number)
    end
  end

  defp at_min?("", _settings), do: false

  defp at_min?(value, %{min: min}) when is_number(min) do
    case parse_number(value) do
      nil -> false
      number -> number <= min
    end
  end

  defp at_min?(_value, _settings), do: false

  defp at_max?("", _settings), do: false

  defp at_max?(value, %{max: max}) when is_number(max) do
    case parse_number(value) do
      nil -> false
      number -> number >= max
    end
  end

  defp at_max?(_value, _settings), do: false

  defp input_mode(assigns, settings) do
    Field.rest_attr(Map.get(assigns, :rest, %{}), :inputmode) ||
      if(settings.allow_decimal, do: "decimal", else: "numeric")
  end

  defp formatted_value(_value, %{format: nil}), do: nil
  defp formatted_value("", _settings), do: nil

  defp formatted_value(value, %{format: format}) do
    case parse_number(value) do
      nil -> nil
      number -> NumberFormat.format_resolved!(%{format | value: number})
    end
  end

  defp value_text("", _assigns, _formatted), do: nil

  defp value_text(value, assigns, formatted) do
    prefix = Map.get(assigns, :prefix)
    suffix = Map.get(assigns, :suffix)
    display = formatted || value

    if Field.present?(prefix) or Field.present?(suffix) do
      "#{prefix}#{display}#{suffix}"
    else
      formatted
    end
  end

  defp increment_label(assigns) do
    label = Map.get(assigns, :increment_label)
    if Field.present?(label), do: label, else: @default_increment_label
  end

  defp decrement_label(assigns) do
    label = Map.get(assigns, :decrement_label)
    if Field.present?(label), do: label, else: @default_decrement_label
  end

  defp slot_assign(assigns, name) do
    case Map.get(assigns, name) do
      nil -> []
      slot -> slot
    end
  end

  defp blank_to_nil(""), do: nil
  defp blank_to_nil(value), do: value

  defp present?(nil), do: false

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end
end
