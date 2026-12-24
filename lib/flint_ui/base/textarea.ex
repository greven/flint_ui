defmodule FlintUI.Base.Textarea do
  @moduledoc """
  Renders a native textarea with a label, an optional sublabel, hint,
  description, help, and errors.

  A textarea collects multi-line free text, such as a bio, a note, or a message.
  It stays a native `<textarea>`, so the browser keeps line breaks, the resize
  handle, and the keyboard behavior.

      <.textarea
        id="bio"
        name="bio"
        label="Bio"
        sublabel="Optional"
        description="A short introduction for your profile."
        rows="4"
        value="I write accessible interfaces."
      />

  Native attributes such as `rows`, `placeholder`, `maxlength`, and `wrap` pass
  through `rest` to the control. The styled layer adds the `size`, `radius`,
  `resize`, and `autogrow` props.

  Pass a `Phoenix.HTML.FormField` to bind the textarea to a form. The component
  derives `id`, `name`, and the current value, and shows the field's errors only
  after it has been used (`Phoenix.Component.used_input?/1`):

      <.textarea field={@form[:bio]} label="Bio" rows="6" />

  This is the standalone field that shares the label, sublabel, description, and
  error contract of `checkbox`, `radio`, and `switch`. `<.input type="textarea">`
  stays available for `CoreComponents` parity, including the prefix and suffix
  slots.

  ## Hint, description, help, and errors

  `hint` adds a short muted note at the end of the label row, beside the label
  and sublabel. `description` renders explanatory text between the label and the
  control. `help` renders supporting text below the control, after it. The
  description and help are linked from the control with `aria-describedby`;
  errors do the same with one paragraph per message. An invalid field also
  carries `aria-invalid="true"`; a caller-supplied `aria-describedby` is
  preserved and the generated ids are appended.

  ## Accessibility

  The label points at the control with `for`, so pass an `id` or bind a `field`
  (which supplies one). `name` is only the form parameter: it does not create an
  id or a label association, matching the `CoreComponents` input contract.
  `sublabel` sits inside the label and is announced with it. The description,
  help, and errors sit outside the label, so they do not join the control's
  accessible name.

  The native `<textarea>` carries the semantics, focus, and keyboard behavior.
  A disabled or read-only control keeps the native attribute, so assistive
  technology announces the state. Always give the control a name with `label`,
  or pass `aria-label`/`aria-labelledby` through `rest`.

  ## Keyboard

  - `Tab` - moves focus into and out of the textarea.
  - `Enter` - inserts a newline; it does not submit the form.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "textarea", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the field root."},
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when the textarea is disabled."
        },
        %{
          name: "[data-invalid]",
          value: "boolean",
          doc: "Present when the field has at least one error."
        },
        %{
          name: "[data-readonly]",
          value: "boolean",
          doc: "Present when the textarea is read-only."
        },
        %{
          name: "[data-required]",
          value: "boolean",
          doc: "Present when the textarea is required."
        }
      ],
      label_group: [
        %{
          name: "[data-part]",
          value: "label_group",
          doc: "Wraps the label and its description so the label stack has its own rhythm."
        }
      ],
      label: [
        %{
          name: "[data-part]",
          value: "label",
          doc:
            "The label and control wrapper. It names the native textarea and holds the control box."
        },
        %{name: "for", value: "string", doc: "The control id, when one is present."}
      ],
      label_text: [
        %{
          name: "[data-part]",
          value: "label_text",
          doc: "The label text and sublabel row above the control."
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
          doc: "Hint text shown inline after the label and sublabel. It stays inside the label,
            so it is announced with the control's name."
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
      control: [
        %{
          name: "[data-part]",
          value: "control",
          doc: "The native `textarea`, which carries the field's HTML and LiveView attributes."
        },
        %{
          name: "[data-field-control]",
          value: "boolean",
          doc: "Opts the control surface into the shared field primitive."
        },
        %{
          name: "id",
          value: "string",
          doc: "The control id, derived from the field when one is not passed."
        },
        %{name: "name", value: "string", doc: "The form parameter name."},
        %{name: "aria-invalid", value: "\"true\"", doc: "Set when the field has errors."},
        %{
          name: "aria-describedby",
          value: "string",
          doc:
            "The description, help, and error message ids, appended to a caller-supplied value."
        }
      ],
      help: [
        %{
          name: "[data-part]",
          value: "help",
          doc: "Supporting text shown below the control and exposed through `aria-describedby`."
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
      {"disabled", attr: "[data-disabled]", doc: "The textarea is disabled."},
      {"readonly", attr: "[data-readonly]", doc: "The textarea is read-only."},
      {"required", attr: "[data-required]", doc: "The textarea is required."}
    ]
  ]

  alias FlintUI.Field

  @impl true
  def meta do
    %Meta{
      name: :textarea,
      type: :form,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{keys: "Tab", description: "Moves focus into and out of the textarea."},
      %Meta.Keyboard{
        keys: "Enter",
        description: "Inserts a newline; it does not submit the form."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    errors = field_errors(assigns)

    %{
      root: %{
        "data-element" => "textarea",
        "data-part" => "root",
        "data-disabled" => Map.get(assigns, :disabled, false),
        "data-invalid" => errors != [],
        "data-readonly" => Map.get(assigns, :readonly, false),
        "data-required" => Map.get(assigns, :required, false)
      },
      label_group: %{
        "data-part" => "label_group"
      },
      label: %{
        "data-part" => "label",
        "for" => derived_id(assigns)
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
      control: %{
        "data-part" => "control",
        "data-field-control" => true
      },
      help: %{
        "data-part" => "help"
      },
      description: %{
        "data-part" => "description"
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

  schema_attrs(:render,
    attrs: [
      # The styled wrapper puts its presentational hooks on the field root while the
      # caller's global attributes stay on the native control. This connector is
      # internal.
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
          "The form parameter name. It does not create an id; pass `id` for a label association."
      },
      %{name: :label, type: :string, default: nil, doc: "The field label."},
      %{
        name: :sublabel,
        type: :string,
        default: nil,
        doc: "A short qualifier shown beside the label, such as `Optional`."
      },
      %{name: :value, type: :any, doc: "The control value. Derived from `field` when omitted."},
      %{
        name: :field,
        type: Phoenix.HTML.FormField,
        doc: "A form field struct retrieved from the form, for example `@form[:bio]`."
      },
      %{
        name: :errors,
        type: :list,
        default: [],
        doc: "Error messages, as translated strings or raw `{message, options}` tuples.
          A field's own errors are used when `field` is given."
      },
      %{
        name: :description,
        type: :string,
        default: nil,
        doc:
          "Explanatory text shown between the label and the control and linked with `aria-describedby`."
      },
      %{
        name: :hint,
        type: :string,
        default: nil,
        doc: "Hint text shown inline after the label and sublabel, at the end of the label row.
          It is announced with the control's name."
      },
      %{
        name: :help,
        type: :string,
        default: nil,
        doc: "Supporting text shown below the control and linked with `aria-describedby`."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc: "Whether the textarea is disabled."
      },
      %{
        name: :readonly,
        type: :boolean,
        default: false,
        doc: "Whether the textarea is read-only. The value stays selectable but not editable."
      },
      %{
        name: :required,
        type: :boolean,
        default: false,
        doc: "Whether the textarea must be filled in."
      },
      %{
        name: :class,
        type: :any,
        default: nil,
        doc: "Additional classes for the native control."
      },
      %{
        name: :rest,
        type: :global,
        include: ~w(autocomplete autocapitalize autofocus cols dirname enterkeyhint form
         inputmode maxlength minlength placeholder rows spellcheck wrap),
        doc: "Additional HTML and LiveView attributes, rendered on the native control."
      }
    ]
  )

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
      <div :if={@label || @sublabel || @hint || @description} {@flint_parts[:label_group]}>
        <label :if={@label || @sublabel || @hint} {@flint_parts[:label]} for={@id}>
          <span {@flint_parts[:label_text]}>
            <span :if={@label}>{@label}</span>
            <span :if={@sublabel} {@flint_parts[:sublabel]}>{@sublabel}</span>
            <span :if={@hint} {@flint_parts[:hint]}>{@hint}</span>
          </span>
        </label>
        <p :if={@description} id={@description_id} {@flint_parts[:description]}>{@description}</p>
      </div>
      <textarea
        id={@id}
        name={@name}
        disabled={@disabled}
        readonly={@readonly}
        required={@required}
        {@control_rest}
        {@flint_parts[:control]}
      >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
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

  defp prepare(assigns) do
    errors = Field.translate_errors(Map.get(assigns, :errors) || [])
    invalid? = errors != []
    id = derived_id(assigns)
    description_id = Field.description_id(id, Map.get(assigns, :description))
    help_id = Field.help_id(id, Map.get(assigns, :help))

    described_by =
      Field.described_by(Map.get(assigns, :rest, %{}), [
        description_id,
        help_id,
        Field.error_ids(id, errors)
      ])

    control_rest =
      Map.get(assigns, :rest, %{})
      |> Map.drop([:"aria-invalid", "aria-invalid", :"aria-describedby", "aria-describedby"])
      |> Field.put_present(:class, Map.get(assigns, :class))
      |> Field.put_present(:"aria-describedby", described_by)
      |> Field.put_present(:"aria-invalid", invalid? && "true")

    assign(assigns,
      id: id,
      name: Map.get(assigns, :name),
      label: Map.get(assigns, :label),
      sublabel: Map.get(assigns, :sublabel),
      hint: Map.get(assigns, :hint),
      value: Map.get(assigns, :value),
      description: Map.get(assigns, :description),
      help: Map.get(assigns, :help),
      disabled: Map.get(assigns, :disabled, false),
      readonly: Map.get(assigns, :readonly, false),
      required: Map.get(assigns, :required, false),
      errors: errors,
      invalid: invalid?,
      description_id: description_id,
      help_id: help_id,
      control_rest: control_rest,
      root_attrs: Map.get(assigns, :root_attrs, %{})
    )
  end

  defp derived_id(assigns) do
    case Map.get(assigns, :id) do
      id when is_binary(id) ->
        id

      _ ->
        case Map.get(assigns, :field) do
          %Phoenix.HTML.FormField{id: id} -> id
          _ -> nil
        end
    end
  end

  defp field_errors(%{field: %Phoenix.HTML.FormField{} = field}) do
    if Phoenix.Component.used_input?(field), do: Field.translate_errors(field.errors), else: []
  end

  defp field_errors(assigns), do: Field.translate_errors(Map.get(assigns, :errors) || [])
end
