defmodule FlintUI.Base.KnownDate do
  @moduledoc """
  Renders a known date as separate day, month, and year fields.

  A known date is a date the user already knows, such as a birthday, an issue
  date, or an expiration. It follows the UK Government Design System date input
  pattern: a labeled group wraps three plain text inputs, so the user types each
  part themselves. There is no popup calendar, no auto-advance, and no clever
  parsing.

      <.known_date
        id="date-of-birth"
        name="date_of_birth"
        label="Date of birth"
        help="For example, 27 3 2007"
      />

  The host submits one canonical ISO 8601 date (`YYYY-MM-DD`) through a hidden
  input named `name`, regardless of the order the fields are rendered in. A
  partial or invalid date submits nothing. `flint.js` composes the hidden value
  as the user types. Without the bundle, the server-rendered value is what
  submits; editing the visible fields does not update it.

  ## Value and form fields

  `value` accepts an ISO date string or a `Date`. Pass a
  `Phoenix.HTML.FormField` to derive `id`, `name`, the current value, and the
  errors. Errors only show once the field has been used
  (`Phoenix.Component.used_input?/1`):

      <.known_date field={@form[:date_of_birth]} label="Date of birth" />

  The visible inputs do not submit their own form parameters. They have no
  `name`; only the hidden input carries `name`. The component id names the
  group, and each part derives its id from it (`<id>-day`, `<id>-month`, and
  `<id>-year`).

  ## Locale-aware field order

  `locale` accepts a BCP-47 locale and changes the order of the three fields:
  most of the world reads day, month, year; `en-US` reads month, day, year; and
  locales such as `ja-JP`, `zh-CN`, `ko-KR`, `hu-HU`, `lt-LT`, and `sv-SE` read
  year, month, day. The labels stay the same; only their position changes.

  When `locale` is omitted, a `lang` attribute passed through the global
  attributes is used. With neither, the default is the European order: day,
  month, year.

  ## Range, required, and validation

  `min` and `max` accept an ISO 8601 string or a `Date` and are checked by the
  hook alongside the validity of the composed date. `required` puts the native
  `required` attribute on each part, so an incomplete date blocks submission in
  the browser. The field also carries `data-invalid` and links its errors to
  every part with `aria-describedby`.

  ## Accessibility

  The root exposes a `group` role and points `aria-labelledby` at the label, so
  assistive technology announces the group name as the user moves between the
  parts. Each part has its own `<label>` (`Day`, `Month`, `Year`), and the
  description, help, and errors are linked from every part.

  `sublabel` renders inside the label row and is announced with the group name.
  The description and help sit outside the label, so they do not join the
  accessible name; they are read from the links instead.

  A disabled group puts the native `disabled` attribute on every part and the
  hidden canonical input. Read-only parts keep their values focusable and
  selectable while preventing edits, and the hidden canonical value still
  submits.

  ## Keyboard

  - `Tab` - moves between the day, month, and year fields, then out of the
    group.
  - `Enter` - submits the form from any part.
  - `Arrow keys` - move the caret within the focused field. The control does
    not auto-advance.
  """

  use FlintUI.Component

  use FlintUI.Behavior, hook: "FlintUI.KnownDate"

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "known_date", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the group root."},
        %{name: "role", value: "\"group\"", doc: "Exposes the parts as one named group."},
        %{
          name: "aria-labelledby",
          value: "string",
          doc: "The label id, when a label is rendered."
        },
        %{
          name: "id",
          value: "string",
          doc:
            "The group id. Derived from `field` when omitted, and generated when neither is given.
            The parts derive their ids from it."
        },
        %{
          name: "phx-hook",
          value: "\"FlintUI.KnownDate\"",
          doc: "Attaches the hook that composes the canonical ISO value."
        },
        %{
          name: "[data-order]",
          value: "\"dmy\" | \"mdy\" | \"ymd\"",
          doc: "The order the three fields are rendered in."
        },
        %{name: "[data-disabled]", value: "boolean", doc: "Present when the group is disabled."},
        %{
          name: "[data-invalid]",
          value: "boolean",
          doc: "Present when the field has at least one error."
        },
        %{
          name: "aria-invalid",
          value: "\"true\"",
          doc: "Set when the field has at least one error."
        },
        %{
          name: "aria-describedby",
          value: "string",
          doc:
            "The description, help, and error message ids, appended to a caller-supplied value."
        },
        %{
          name: "[data-readonly]",
          value: "boolean",
          doc: "Present when the parts are read-only."
        },
        %{name: "[data-required]", value: "boolean", doc: "Present when the date is required."},
        %{
          name: "[data-min]",
          value: "string",
          doc: "The earliest accepted date as `YYYY-MM-DD`, when `min` is set."
        },
        %{
          name: "[data-max]",
          value: "string",
          doc: "The latest accepted date as `YYYY-MM-DD`, when `max` is set."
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
          doc: "The group label, named by the root with `aria-labelledby`."
        },
        %{name: "id", value: "string", doc: "The label id, derived from the group id."}
      ],
      label_text: [
        %{name: "[data-part]", value: "label_text", doc: "The label and sublabel row."}
      ],
      sublabel: [
        %{
          name: "[data-part]",
          value: "sublabel",
          doc: "A short muted qualifier shown after the label text, such as `Optional`."
        }
      ],
      description: [
        %{
          name: "[data-part]",
          value: "description",
          doc:
            "Explanatory text shown between the label and the fields and exposed through `aria-describedby`."
        },
        %{name: "id", value: "string", doc: "The description id, derived from the group id."}
      ],
      fields: [
        %{
          name: "[data-part]",
          value: "fields",
          doc: "The row that lays out the day, month, and year blocks."
        }
      ],
      field: [
        %{
          name: "[data-part]",
          value: "field",
          doc: "One field block, holding a part label and its native input."
        },
        %{
          name: "[data-field]",
          value: "\"day\" | \"month\" | \"year\"",
          doc: "Identifies which part of the date the block holds."
        }
      ],
      field_label: [
        %{
          name: "[data-part]",
          value: "field_label",
          doc: "The visible `Day`, `Month`, or `Year` label for one part."
        },
        %{name: "for", value: "string", doc: "The part input id."}
      ],
      control: [
        %{
          name: "[data-part]",
          value: "control",
          doc:
            "A native text input for one date part. Three inputs render, marked with `data-field`."
        },
        %{
          name: "type",
          value: "\"text\"",
          doc: "The native text type, with a numeric input mode."
        },
        %{
          name: "id",
          value: "string",
          doc: "`<group id>-day`, `<group id>-month`, or `<group id>-year`."
        },
        %{name: "inputmode", value: "\"numeric\"", doc: "Asks touch keyboards for digits."},
        %{name: "pattern", value: "\"[0-9]*\"", doc: "Restricts form submission to digits."},
        %{
          name: "maxlength",
          value: "number",
          doc: "Two characters for day and month, four for the year."
        },
        %{
          name: "autocomplete",
          value: "string",
          doc:
            "Derived from `autocomplete`: `bday` expands to `bday-day`, `bday-month`, and `bday-year`."
        },
        %{
          name: "aria-invalid",
          value: "\"true\"",
          doc: "Set on every part when the field has errors."
        },
        %{
          name: "aria-describedby",
          value: "string",
          doc:
            "The description, help, and error message ids, appended to a caller-supplied value."
        },
        %{
          name: "[data-field]",
          value: "\"day\" | \"month\" | \"year\"",
          doc: "Identifies which date part the input edits."
        },
        %{
          name: "[data-field-control]",
          value: "boolean",
          doc: "Opts the input into the shared field primitive."
        }
      ],
      value: [
        %{
          name: "[data-part]",
          value: "value",
          doc:
            "The hidden input that submits the canonical ISO date. It is disabled while the date
            is incomplete or invalid."
        },
        %{name: "name", value: "string", doc: "The form parameter name."},
        %{
          name: "value",
          value: "string",
          doc: "The canonical ISO date, or absent when it is incomplete or invalid."
        },
        %{
          name: "disabled",
          value: "boolean",
          doc: "Present when the group is disabled or the date is incomplete or invalid."
        }
      ],
      help: [
        %{
          name: "[data-part]",
          value: "help",
          doc: "Supporting text shown below the fields and exposed through `aria-describedby`."
        },
        %{name: "id", value: "string", doc: "The help id, derived from the group id."}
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
          doc: "The error id, derived from the group id and the message index."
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
      {"disabled", attr: "[data-disabled]", doc: "The group is disabled."},
      {"readonly", attr: "[data-readonly]", doc: "The parts are read-only."},
      {"required", attr: "[data-required]", doc: "The date is required."}
    ]
  ]

  alias FlintUI.{API, Field}

  @field_orders %{
    "dmy" => ~w(day month year),
    "mdy" => ~w(month day year),
    "ymd" => ~w(year month day)
  }

  @field_labels %{"day" => "Day", "month" => "Month", "year" => "Year"}
  @field_max_lengths %{"day" => 2, "month" => 2, "year" => 4}
  @field_sizes %{"day" => 2, "month" => 2, "year" => 4}

  @year_first_languages ~w(ja zh ko hu lt fa sv)
  @month_first_english_regions ~w(us ph bz pr as gu mh mp um vi)

  @impl true
  def meta do
    %Meta{
      name: :known_date,
      type: :form,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description: "Moves between the day, month, and year fields, then out of the group."
      },
      %Meta.Keyboard{
        keys: "Enter",
        description: "Submits the form from any part."
      },
      %Meta.Keyboard{
        keys: "Arrow keys",
        description: "Move the caret within the focused field. The control does not auto-advance."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    derived = derive(assigns)

    root =
      %{
        "id" => derived.id,
        "phx-hook" => hook_name(),
        "data-element" => "known_date",
        "data-part" => "root",
        "data-order" => derived.order_key,
        "data-disabled" => Map.get(assigns, :disabled, false),
        "data-invalid" => derived.errors != [],
        "data-readonly" => Map.get(assigns, :readonly, false),
        "data-required" => Map.get(assigns, :required, false)
      }
      |> Field.put_present("data-min", derived.min)
      |> Field.put_present("data-max", derived.max)
      |> Map.put("role", "group")
      |> Field.put_present("aria-labelledby", group_label_id(assigns, derived.id))

    %{
      root: root,
      label_group: %{"data-part" => "label_group"},
      label: %{
        "data-part" => "label",
        "id" => group_label_id(assigns, derived.id)
      },
      label_text: %{"data-part" => "label_text"},
      sublabel: %{"data-part" => "sublabel"},
      description: %{"data-part" => "description"},
      fields: %{"data-part" => "fields"},
      field: %{"data-part" => "field"},
      field_label: %{"data-part" => "field_label"},
      control: %{
        "data-part" => "control",
        "type" => "text",
        "inputmode" => "numeric",
        "data-field-control" => true
      },
      value: %{"data-part" => "value"},
      help: %{"data-part" => "help"},
      error: %{"data-part" => "error"},
      error_icon: %{"data-part" => "error_icon", "aria-hidden" => "true"}
    }
  end

  # The public attrs are also the docs API, so keep `doc: false` on internal
  # connectors only.
  @doc false

  schema_attrs(:render,
    attrs: [
      # The styled wrapper puts its presentational hooks on the group root while the
      # caller's global attributes stay on the native part inputs. This connector is
      # internal.
      %{name: :root_attrs, type: :map, default: %{}, doc: false},
      %{
        name: :id,
        type: :any,
        default: nil,
        doc:
          "The group id. Derived from `field` when omitted, and generated when neither is given.
          The part inputs derive their ids from it."
      },
      %{
        name: :name,
        type: :any,
        doc:
          "The form parameter name. Derived from `field` when omitted. Only the hidden canonical input submits it."
      },
      %{
        name: :label,
        type: :string,
        default: nil,
        doc: "The group label, named by the root with `aria-labelledby`."
      },
      %{
        name: :sublabel,
        type: :string,
        default: nil,
        doc: "A short qualifier shown beside the label, such as `Optional`."
      },
      %{
        name: :value,
        type: :any,
        doc: "The date as an ISO 8601 string or a `Date`. Derived from `field` when omitted."
      },
      %{
        name: :field,
        type: Phoenix.HTML.FormField,
        doc: "A form field struct retrieved from the form, for example `@form[:date_of_birth]`."
      },
      %{
        name: :errors,
        type: :list,
        default: [],
        doc: "Error messages, as translated strings or raw `{message, options}` tuples.
          A field's own errors are used when `field` is given."
      },
      %{
        name: :locale,
        type: :string,
        default: nil,
        doc:
          "A BCP-47 locale that selects the field order. `en-US` is month-first; `ja-JP`, `zh-CN`, `ko-KR`, `hu-HU`,
          `lt-LT`, and `sv-SE` are year-first; everything else is day-first. Defaults to a `lang` attribute from the
          global attributes, then day-first."
      },
      %{
        name: :min,
        type: :any,
        default: nil,
        doc: "The earliest accepted date as an ISO 8601 string or a `Date`."
      },
      %{
        name: :max,
        type: :any,
        default: nil,
        doc: "The latest accepted date as an ISO 8601 string or a `Date`."
      },
      %{
        name: :autocomplete,
        type: :string,
        default: nil,
        doc:
          "Browser autofill family. `bday` expands to `bday-day`, `bday-month`, and `bday-year`; `on` and `off` apply to
          every part, any other value is forwarded only to the year part."
      },
      %{
        name: :description,
        type: :string,
        default: nil,
        doc:
          "Explanatory text shown between the label and the fields and linked with `aria-describedby`."
      },
      %{
        name: :help,
        type: :string,
        default: nil,
        doc: "Supporting text shown below the control and linked with `aria-describedby`."
      },
      %{name: :disabled, type: :boolean, default: false, doc: "Whether the group is disabled."},
      %{
        name: :readonly,
        type: :boolean,
        default: false,
        doc: "Whether the parts are read-only. The values stay focusable and selectable,
          and the hidden canonical value still submits."
      },
      %{
        name: :required,
        type: :boolean,
        default: false,
        doc: "Whether the date must be complete."
      },
      %{name: :class, type: :any, default: nil, doc: "Additional classes for the group root."},
      %{
        name: :rest,
        type: :global,
        include: ~w(autofocus form tabindex),
        doc: "Additional HTML and LiveView attributes, rendered on every part input.
          A `lang` attribute also selects the field order."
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
    <div
      {@flint_parts[:root]}
      {@root_attrs}
      lang={@locale}
      aria-invalid={@invalid && "true"}
      aria-describedby={@describedby}
      class={@class}
    >
      <div :if={@label || @sublabel || @description} {@flint_parts[:label_group]}>
        <span :if={@label || @sublabel} id={@label_id} {@flint_parts[:label]}>
          <span {@flint_parts[:label_text]}>
            <span :if={@label}>{@label}</span>
            <span :if={@sublabel} {@flint_parts[:sublabel]}>{@sublabel}</span>
          </span>
        </span>

        <p :if={@description} id={@description_id} {@flint_parts[:description]}>{@description}</p>
      </div>

      <div {@flint_parts[:fields]}>
        <div :for={part <- @parts} {@flint_parts[:field]} data-field={part.key}>
          <label {@flint_parts[:field_label]} for={part.id}>{part.label}</label>
          <input
            type="text"
            id={part.id}
            value={part.value}
            size={part.size}
            maxlength={part.maxlength}
            inputmode="numeric"
            pattern="[0-9]*"
            autocomplete={part.autocomplete}
            autofocus={part.first? && Field.rest_attr(@rest, :autofocus)}
            disabled={@disabled}
            readonly={@readonly}
            required={@required}
            aria-invalid={@invalid && "true"}
            aria-describedby={@describedby}
            {@control_rest}
            data-field={part.key}
            {@flint_parts[:control]}
          />
        </div>
      </div>

      <input
        type="hidden"
        name={@name}
        value={@canonical_iso}
        disabled={@disabled or is_nil(@canonical_iso)}
        form={Field.rest_attr(@rest, :form)}
        {@flint_parts[:value]}
      />

      <p :if={@help} id={@help_id} {@flint_parts[:help]}>{@help}</p>

      <p
        :for={{message, index} <- Enum.with_index(@errors, 1)}
        id={Field.error_id(@root_id, index)}
        {@flint_parts[:error]}
      >
        <Field.error_icon attrs={@flint_parts[:error_icon]} />
        {message}
      </p>
    </div>
    """
  end

  defp prepare(assigns) do
    derived = derive(assigns)
    errors = derived.errors
    invalid? = errors != []
    rest = Map.get(assigns, :rest, %{})
    description_id = Field.description_id(derived.id, Map.get(assigns, :description))
    help_id = Field.help_id(derived.id, Map.get(assigns, :help))

    describedby =
      Field.described_by(rest, [description_id, help_id, Field.error_ids(derived.id, errors)])

    control_rest =
      rest
      |> Map.drop([
        :autofocus,
        "autofocus",
        :"aria-invalid",
        "aria-invalid",
        :"aria-describedby",
        "aria-describedby"
      ])
      |> Field.put_present(:"aria-describedby", describedby)
      |> Field.put_present(:"aria-invalid", invalid? && "true")

    parts =
      derived.order
      |> Enum.with_index()
      |> Enum.map(fn {key, index} ->
        %{
          key: key,
          label: Map.fetch!(@field_labels, key),
          id: part_id(derived.id, key),
          value: Map.get(derived.parts, key, ""),
          size: Map.fetch!(@field_sizes, key),
          maxlength: Map.fetch!(@field_max_lengths, key),
          autocomplete: field_autocomplete(Map.get(assigns, :autocomplete), key),
          first?: index == 0
        }
      end)

    assign(assigns,
      name: Map.get(assigns, :name),
      label: Map.get(assigns, :label),
      sublabel: Map.get(assigns, :sublabel),
      description: Map.get(assigns, :description),
      help: Map.get(assigns, :help),
      locale: Map.get(assigns, :locale),
      disabled: Map.get(assigns, :disabled, false),
      readonly: Map.get(assigns, :readonly, false),
      required: Map.get(assigns, :required, false),
      errors: errors,
      invalid: invalid?,
      root_id: derived.id,
      label_id: group_label_id(assigns, derived.id),
      canonical_iso: derived.canonical_iso,
      description_id: description_id,
      help_id: help_id,
      describedby: if(describedby == "", do: nil, else: describedby),
      control_rest: control_rest,
      parts: parts,
      rest: rest,
      root_attrs: Map.get(assigns, :root_attrs, %{})
    )
  end

  defp derive(assigns) do
    rest = Map.get(assigns, :rest, %{})
    id = root_id(assigns)
    errors = field_errors(assigns)
    min = normalize_date(Map.get(assigns, :min))
    max = normalize_date(Map.get(assigns, :max))
    iso = normalize_date(value(assigns))
    in_range? = in_range?(iso, min, max)
    order_key = order_key(Map.get(assigns, :locale) || Field.rest_attr(rest, :lang))

    %{
      id: id,
      errors: errors,
      min: min,
      max: max,
      canonical_iso: if(in_range?, do: iso, else: nil),
      parts: if(iso, do: date_parts(iso), else: %{}),
      order: Map.fetch!(@field_orders, order_key),
      order_key: order_key
    }
  end

  defp value(assigns) do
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

  defp normalize_date(%Date{} = date), do: Date.to_iso8601(date)
  defp normalize_date(nil), do: nil

  defp normalize_date(value) when is_binary(value) do
    case Date.from_iso8601(String.trim(value)) do
      {:ok, date} -> Date.to_iso8601(date)
      _ -> nil
    end
  end

  defp normalize_date(_value), do: nil

  defp date_parts(iso) do
    [year, month, day] = String.split(iso, "-")
    %{"day" => day, "month" => month, "year" => year}
  end

  defp in_range?(nil, _min, _max), do: false
  defp in_range?(iso, min, max), do: at_or_after?(iso, min) and at_or_before?(iso, max)
  defp at_or_after?(_iso, nil), do: true
  defp at_or_after?(iso, min), do: iso >= min
  defp at_or_before?(_iso, nil), do: true
  defp at_or_before?(iso, max), do: iso <= max

  defp order_key(nil), do: "dmy"
  defp order_key(""), do: "dmy"

  defp order_key(locale) when is_binary(locale) do
    parts = locale |> String.replace("_", "-") |> String.downcase() |> String.split("-")
    [language | rest] = parts
    region = Enum.find(rest, &Regex.match?(~r/^[a-z]{2}$/, &1))

    cond do
      language in @year_first_languages -> "ymd"
      language == "en" and region in @month_first_english_regions -> "mdy"
      language == "es" and region == "us" -> "mdy"
      language == "en" and region == "ca" -> "ymd"
      true -> "dmy"
    end
  end

  defp field_autocomplete("bday", key), do: "bday-" <> key
  defp field_autocomplete(value, _key) when value in ["on", "off"], do: value
  defp field_autocomplete(value, "year") when is_binary(value) and value != "", do: value
  defp field_autocomplete(_value, _key), do: nil

  defp root_id(assigns) do
    case Map.get(assigns, :id) do
      id when is_binary(id) and id != "" ->
        id

      _ ->
        case Map.get(assigns, :field) do
          %Phoenix.HTML.FormField{id: id} when is_binary(id) and id != "" -> id
          _ -> API.use_id("fl-known-date")
        end
    end
  end

  defp part_id(id, key) when is_binary(id), do: "#{id}-#{key}"

  defp group_label_id(assigns, id) when is_binary(id) do
    if Field.present?(Map.get(assigns, :label)) or Field.present?(Map.get(assigns, :sublabel)) do
      "#{id}-label"
    end
  end

  defp field_errors(%{field: %Phoenix.HTML.FormField{} = field}) do
    if Phoenix.Component.used_input?(field), do: Field.translate_errors(field.errors), else: []
  end

  defp field_errors(assigns), do: Field.translate_errors(Map.get(assigns, :errors) || [])
end
