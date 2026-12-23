defmodule FlintUI.Base.DatePicker do
  @moduledoc """
  Renders a form field that opens a calendar popup for one date, several dates,
  or a date range.

  The picker is the form-field half of the calendar. It owns the label stack,
  the trigger, the popup, the presets, and the hidden inputs; the grid comes
  from the shared calendar engine, so the two components select dates the same
  way.

      <.date_picker
        field={@form[:starts_on]}
        label="Start date"
        min={~D[2026-01-01]}
        disabled_dates={[:weekends]}
        presets={[{"Today", Date.utc_today()}]}
        clearable
      />

  ## Selection

  `selection` is `"single"` (the default), `"multiple"`, or `"range"`; `value`
  follows that shape. A range is two form fields:

      <.date_picker
        field={@form[:check_in]}
        end_field={@form[:check_out]}
        selection="range"
        label="Stay period"
      />

  `field` derives the start id, name, value, and errors; `end_field` does the
  same for the end. Without `field`, pass `name` and `end_name` for range
  (`end_name` is required, because the two endpoints submit as two parameters).
  Dates submit as canonical ISO 8601 dates (`YYYY-MM-DD`).

  ## Values and hidden inputs

  The hidden inputs are the form source of truth. `flint.js` keeps them in sync
  and dispatches `input` and `change` on them, so a form-level `phx-change`
  sees the new value exactly as it would from a native input. Single and range
  render one or two inputs even when empty (with `value=""`), so clearing
  submits. Multiple renders one input per value and one empty input when
  nothing is selected; filter the empty value server-side:

      values = params["dates"] |> List.wrap() |> Enum.reject(&(&1 == ""))

  An incomplete range never submits half a range.

  ## Display

  `format` is `"short"`, `"medium"`, `"long"`, or `"full"` and matches
  `FlintUI.Format.date/2`; the client formats the label with the locale's
  `Intl.DateTimeFormat` using the same style. The initial label is rendered on
  the server; configure the date formatter when the server's English defaults do
  not match the client locale, so the first paint agrees with later selections.
  Multiple selection shows `count_label` (`"%{count} dates"` by default). A
  range joins the two formatted dates with `range_separator`.

  `indicator_position` places the calendar icon at the start (the default) or
  the end. On the right it follows the select control: the clear button comes
  before the icon.

  ## Multiple months, week numbers, and day content

  `number_of_months` shows up to four consecutive day-view months side by side
  in the popup, which is the common layout for a range picker. `week_numbers`
  adds an ISO-8601 week column. `weekday_format` abbreviates the weekday
  headers as `"two_letter"` (`Su`, the default), `"short"` (`Sun`), `"narrow"`
  (`S`), or `"long"` (`Sunday`). All forward to the shared calendar engine.

  The `:day` slot replaces a specific date's day number with server-rendered
  content. Each entry needs a `date`; the client copies the content into the
  matching cell when it renders that month.

  ## Typeable input

  Set `typeable` to turn the trigger into a real text input. The input accepts
  typed dates directly and the calendar icon remains the only way to open the
  popup. Separators are inserted while typing.

  `input_format` controls the typed mask: `dd`, `mm`, `yyyy`, and `yy` are
  tokens and every other character is a literal separator. The default is
  `"yyyy-mm-dd"`; for example:

      <.date_picker field={@form[:due_on]} typeable input_format="dd/mm/yyyy" />

  The submitted value is still the canonical ISO date. `yy` is read as
  `2000..2099`. `typeable` supports `selection="single"` because a range or a
  list has no single textual cursor; use the popup for those modes.

  ## Prefix and suffix

  The picker mirrors the input affixes: `:inner_prefix` and `:inner_suffix` sit
  inside the control border, while `:outer_prefix` and `:outer_suffix` become
  joined addons around it. Each slot accepts a `class`.

  When an inner slot is on the calendar-icon side, its content replaces the
  icon inside the opener. With the default left icon, `:inner_prefix` replaces
  the calendar icon and `:inner_suffix` renders as a normal affix; with
  `indicator_position="right"` the sides swap. Keep content on the icon side
  non-interactive, because it sits inside the button that opens the popup.

  ## Bounds and disabled dates

  `min` and `max` are inclusive. `disabled_dates` accepts the same union as
  `<.calendar>`: dates, `Date.Range`s, `:weekends`, `:weekdays`,
  `{:weekday, 1..7}`, and `{:month_day, month, day}`.

  ## Presets

  `presets` is a list of `{label, value}`. The value follows `selection`; a
  range preset is a `{start, end}` tuple. Presets render in the popup and
  navigate the calendar to the selected month. `Today` is a preset, not a
  separate prop.

  ## Forms and errors

  Pass a `Phoenix.HTML.FormField` to derive `id`, `name`, value, and errors.
  Errors only show once the field has been used
  (`Phoenix.Component.used_input?/1`). `label`, `sublabel`, `hint`,
  `description`, `help`, and `errors` follow the same contract as the other
  fields.

  `readonly` keeps the value visible and focusable but prevents opening the
  picker. `disabled` disables the trigger and the hidden inputs. `required`
  exposes `aria-required`; server validation remains the source of truth.

  ## Accessibility

  The trigger is a button with `aria-haspopup="dialog"`, `aria-expanded`, and
  `aria-controls`; the label points at it with `for`. The popup is a dialog
  labelled by the field label (or `aria-label`), and focus moves into the
  selected day, today, or the first day of the month. The grid uses roving
  focus: one day is tabbable, the arrow keys move between days, and the popup
  traps focus while open.

  ## Keyboard

  - `Enter` / `Space` - opens the popup on the trigger.
  - `Arrow keys` - moves between days; `Home`/`End` reach the week edges.
  - `PageUp` / `PageDown` - previous or next month.
  - `Shift+PageUp` / `Shift+PageDown` - previous or next year.
  - `Enter` / `Space` - selects the focused day.
  - `Escape` - closes the popup and returns focus to the trigger.
  - `Tab` / `Shift+Tab` - cycles through the popup controls.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "date_picker", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "The field root. It carries the client configuration."
        },
        %{
          name: "id",
          value: "string",
          doc: "The field id, derived from `field` or `name` and generated when neither is given."
        },
        %{
          name: "phx-hook",
          value: "\"FlintUI.DatePicker\"",
          doc:
            "Attaches the hook that opens the popup, renders the calendar, and syncs the inputs."
        },
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "The popup state, managed by the hook."
        },
        %{
          name: "[data-selection]",
          value: "\"single\" | \"multiple\" | \"range\"",
          doc: "What the picker selects."
        },
        %{
          name: "[data-values]",
          value: "JSON array",
          doc: "The selected ISO dates, used by the hook to reconcile with the server."
        },
        %{
          name: "[data-filled]",
          value: "boolean",
          doc: "Present when at least one date is selected."
        },
        %{
          name: "[data-invalid]",
          value: "boolean",
          doc: "Present when the field has at least one error."
        },
        %{name: "[data-disabled]", value: "boolean", doc: "Present when the picker is disabled."},
        %{
          name: "[data-readonly]",
          value: "boolean",
          doc: "Present when the picker is read-only."
        },
        %{name: "[data-required]", value: "boolean", doc: "Present when the picker is required."},
        %{
          name: "[data-format]",
          value: "\"short\" | \"medium\" | \"long\" | \"full\"",
          doc: "The trigger label format, read by the hook."
        },
        %{
          name: "[data-range-separator]",
          value: "string",
          doc: "The text between the two formatted dates in a range."
        },
        %{
          name: "[data-count-label]",
          value: "string",
          doc: "The multiple-selection summary, with `%{count}` replaced."
        },
        %{
          name: "[data-placeholder]",
          value: "string",
          doc: "The empty-state text."
        },
        %{
          name: "[data-close-on-select]",
          value: "\"true\" | \"false\"",
          doc: "Whether picking a date closes the popup."
        },
        %{
          name: "[data-disabled-dates]",
          value: "JSON array",
          doc: "The disabled-date patterns, read by the hook."
        },
        %{
          name: "[data-placement]",
          value: "\"top\" | \"bottom\" | \"left\" | \"right\"",
          doc: "The preferred popup side."
        },
        %{
          name: "[data-align]",
          value: "\"start\" | \"center\" | \"end\"",
          doc: "The preferred alignment along the popup side."
        },
        %{
          name: "[data-offset]",
          value: "number",
          doc: "The gap between the control and the popup, in pixels."
        },
        %{
          name: "[data-month]",
          value: "string",
          doc: "The initial displayed month as `YYYY-MM`, when set."
        },
        %{name: "[data-locale]", value: "string", doc: "The locale, when one is set."},
        %{
          name: "lang",
          value: "string",
          doc: "The locale rendered as the document language, when set."
        },
        %{
          name: "[data-week-start]",
          value: "1..7",
          doc: "The first day of the week, when set."
        },
        %{
          name: "[data-today]",
          value: "string",
          doc: "The highlighted day as `YYYY-MM-DD`, when set."
        },
        %{name: "[data-min]", value: "string", doc: "The earliest selectable date, when set."},
        %{name: "[data-max]", value: "string", doc: "The latest selectable date, when set."},
        %{
          name: "[data-indicator-position]",
          value: "\"left\" | \"right\"",
          doc: "Which side of the field shows the calendar icon."
        },
        %{
          name: "[data-number-of-months]",
          value: "1..4",
          doc: "The number of consecutive day-view months shown in the popup."
        },
        %{
          name: "[data-week-numbers]",
          value: "boolean",
          doc: "Present when the popup calendar shows ISO-8601 week numbers."
        },
        %{
          name: "[data-weekday-format]",
          value: "short | narrow | two_letter | long",
          doc: "How weekday header labels in the popup calendar are abbreviated."
        },
        %{name: "[data-name]", value: "string", doc: "The form parameter name, when set."},
        %{
          name: "[data-end-name]",
          value: "string",
          doc: "The range end form parameter name, when set."
        },
        %{
          name: "[data-form]",
          value: "string",
          doc: "The form id for the hidden inputs, when set."
        },
        %{
          name: "[data-on-change]",
          value: "string",
          doc: "The server event pushed on a complete selection change, when set."
        },
        %{
          name: "[data-clearable]",
          value: "boolean",
          doc: "Present when the clear button renders."
        },
        %{
          name: "[data-hide-outside-days]",
          value: "boolean",
          doc: "Present when adjacent-month days are hidden."
        },
        %{
          name: "[data-default-view]",
          value: "\"day\" | \"month\" | \"year\"",
          doc: "The initial drill-down view."
        },
        %{
          name: "[data-typeable]",
          value: "boolean",
          doc: "Present when the field is a text input instead of a button."
        },
        %{
          name: "[data-input-format]",
          value: "string",
          doc: "The typeable input mask, when `typeable` is set."
        },
        %{
          name: "[data-input-invalid]",
          value: "boolean",
          doc: "Present when the typed text is not a selectable date."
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
          doc: "The field label, associated with the trigger."
        },
        %{name: "for", value: "string", doc: "The trigger id."},
        %{name: "id", value: "string", doc: "The label id, derived from the field id."}
      ],
      label_text: [
        %{name: "[data-part]", value: "label_text", doc: "The label and sublabel row."}
      ],
      sublabel: [
        %{
          name: "[data-part]",
          value: "sublabel",
          doc: "A short muted qualifier shown after the label."
        }
      ],
      hint: [
        %{
          name: "[data-part]",
          value: "hint",
          doc:
            "Hint text shown inline after the label and sublabel. It stays inside the label, so it is announced with the control's name."
        }
      ],
      description: [
        %{
          name: "[data-part]",
          value: "description",
          doc: "Explanatory text linked with `aria-describedby`."
        },
        %{name: "id", value: "string", doc: "The description id, derived from the field id."}
      ],
      row: [
        %{
          name: "[data-part]",
          value: "row",
          doc:
            "The control row that holds the outer prefix and suffix around the bordered control."
        }
      ],
      outer_prefix: [
        %{
          name: "[data-part]",
          value: "outer_prefix",
          doc: "Content outside the control border, before it."
        }
      ],
      control: [
        %{
          name: "[data-part]",
          value: "control",
          doc: "The bordered field control, rendered as a row."
        },
        %{
          name: "[data-field-control]",
          value: "boolean",
          doc: "Opts the control into the shared field primitive."
        }
      ],
      inner_prefix: [
        %{
          name: "[data-part]",
          value: "inner_prefix",
          doc:
            "Content inside the control before the text. On the icon side it sits inside the opener and replaces the calendar icon."
        }
      ],
      trigger: [
        %{
          name: "[data-part]",
          value: "trigger",
          doc: "The button or text input at the center of the control."
        },
        %{
          name: "type",
          value: "\"button\" | \"text\"",
          doc: "A button normally, or a text input when `typeable` is set."
        },
        %{name: "id", value: "string", doc: "`<field id>-trigger`; the label points at it."},
        %{
          name: "aria-describedby",
          value: "string",
          doc: "The description, help, and error message ids."
        },
        %{name: "aria-invalid", value: "\"true\"", doc: "Set when the field has errors."},
        %{name: "aria-required", value: "\"true\"", doc: "Set when the field is required."},
        %{
          name: "aria-disabled",
          value: "\"true\"",
          doc: "Set when the picker is disabled or read-only."
        },
        %{
          name: "aria-haspopup",
          value: "\"dialog\"",
          doc: "The trigger opens the popup dialog."
        },
        %{
          name: "aria-expanded",
          value: "\"true\" | \"false\"",
          doc: "The popup state, managed by the hook."
        },
        %{name: "aria-controls", value: "string", doc: "The popup content id."}
      ],
      value: [
        %{
          name: "[data-part]",
          value: "value",
          doc: "The formatted selection, or the placeholder."
        },
        %{
          name: "[data-placeholder]",
          value: "boolean",
          doc: "Present while the placeholder is shown."
        }
      ],
      indicator: [
        %{
          name: "[data-part]",
          value: "indicator",
          doc:
            "The calendar icon. With `typeable` it is a button that opens the popup; otherwise it is decorative inside the trigger."
        },
        %{
          name: "aria-hidden",
          value: "\"true\"",
          doc: "Set only when the indicator is decorative."
        },
        %{
          name: "aria-haspopup",
          value: "\"dialog\"",
          doc: "Set when the indicator is a button that opens the popup."
        },
        %{
          name: "aria-expanded",
          value: "\"true\" | \"false\"",
          doc: "The popup state, managed by the hook."
        },
        %{name: "aria-controls", value: "string", doc: "The popup content id."},
        %{
          name: "type",
          value: "\"button\"",
          doc: "With `typeable` the indicator is a button that opens the popup."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name of the indicator button."
        },
        %{
          name: "aria-disabled",
          value: "\"true\"",
          doc: "Set on the indicator button when the picker is read-only."
        }
      ],
      inner_suffix: [
        %{
          name: "[data-part]",
          value: "inner_suffix",
          doc:
            "Content inside the control after the text. On the icon side it sits inside the opener and replaces the calendar icon."
        }
      ],
      clear: [
        %{
          name: "[data-part]",
          value: "clear",
          doc: "The clear button, shown while a value is selected."
        },
        %{name: "type", value: "\"button\"", doc: "The clear button never submits the form."},
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name, from `clear_label`."
        },
        %{
          name: "hidden",
          value: "boolean",
          doc: "Present while no value is selected or the picker is disabled."
        }
      ],
      outer_suffix: [
        %{
          name: "[data-part]",
          value: "outer_suffix",
          doc: "Content outside the control border, after it."
        }
      ],
      inputs: [
        %{
          name: "[data-part]",
          value: "inputs",
          doc: "The container the hook rebuilds with the hidden form inputs."
        }
      ],
      input: [
        %{
          name: "[data-part]",
          value: "input",
          doc: "One hidden input that carries a canonical ISO date."
        },
        %{
          name: "[data-role]",
          value: "\"start\" | \"end\"",
          doc: "The endpoint role for a range."
        }
      ],
      content: [
        %{
          name: "[data-part]",
          value: "content",
          doc: "The popup dialog, rendered in the browser top layer."
        },
        %{name: "role", value: "\"dialog\"", doc: "The popup is a non-modal dialog."},
        %{name: "id", value: "string", doc: "The popup content id."},
        %{
          name: "popover",
          value: "\"manual\"",
          doc: "Renders the popup in the browser top layer."
        },
        %{
          name: "aria-labelledby",
          value: "string",
          doc: "The label id, or a caller-supplied value."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name when no label labels the popup."
        },
        %{name: "[data-state]", value: "\"open\" | \"closed\"", doc: "The popup state."},
        %{
          name: "[data-side]",
          value: "\"top\" | \"bottom\" | \"left\" | \"right\"",
          doc: "The resolved side after collision handling."
        },
        %{
          name: "[data-align]",
          value: "\"start\" | \"center\" | \"end\"",
          doc: "The resolved alignment after collision handling."
        },
        %{
          name: "[data-elevation]",
          value: "boolean",
          doc: "Marks the popup for the theme's elevated surface."
        }
      ],
      body: [
        %{
          name: "[data-part]",
          value: "body",
          doc: "The row that lays out the calendar and the presets."
        }
      ],
      calendar: [
        %{
          name: "[data-element]",
          value: "calendar",
          doc: "The calendar grid mounted inside the popup. It shares the calendar parts."
        },
        %{
          name: "[data-part]",
          value: "calendar",
          doc: "The mount point the hook fills with the calendar grid."
        },
        %{name: "id", value: "string", doc: "The calendar mount id, derived from the field id."},
        %{
          name: "phx-update",
          value: "\"ignore\"",
          doc: "The hook owns the calendar grid, so LiveView never patches it."
        }
      ],
      day_content: [
        %{
          name: "[data-part]",
          value: "day-content",
          doc: "The wrapper around server-rendered content from the `:day` slot."
        }
      ],
      header: [
        %{
          name: "[data-part]",
          value: "header",
          doc: "Custom content above the calendar, rendered from the `:header` slot."
        }
      ],
      presets: [
        %{name: "[data-part]", value: "presets", doc: "The preset sidebar."}
      ],
      preset: [
        %{name: "[data-part]", value: "preset", doc: "One preset button."},
        %{name: "type", value: "\"button\"", doc: "The preset button never submits the form."},
        %{name: "[data-values]", value: "JSON array", doc: "The ISO dates the preset selects."}
      ],
      footer: [
        %{
          name: "[data-part]",
          value: "footer",
          doc: "Custom content below the calendar, rendered from the `:footer` slot."
        }
      ],
      help: [
        %{
          name: "[data-part]",
          value: "help",
          doc: "Supporting text linked with `aria-describedby`."
        },
        %{name: "id", value: "string", doc: "The help id, derived from the field id."}
      ],
      error: [
        %{name: "[data-part]", value: "error", doc: "One error message."},
        %{
          name: "id",
          value: "string",
          doc: "The error id, derived from the field id and the message index."
        }
      ],
      error_icon: [
        %{
          name: "[data-part]",
          value: "error_icon",
          doc: "The decorative warning icon that precedes each error."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The icon is decorative; the error text carries the message."
        }
      ]
    ],
    states: [
      {"open", attr: "[data-state]", value: "open", doc: "The popup is open."},
      {"closed", attr: "[data-state]", value: "closed", doc: "The popup is closed."},
      {"filled", attr: "[data-filled]", doc: "At least one date is selected."},
      {"invalid", attr: "[data-invalid]", doc: "The field has at least one error."},
      {"disabled", attr: "[data-disabled]", doc: "The picker is disabled."},
      {"readonly", attr: "[data-readonly]", doc: "The picker is read-only."}
    ]
  ]

  alias FlintUI.{API, Field}
  alias FlintUI.Calendar.Values

  @views ~w(day month year)
  @formats ~w(short medium long full)
  @placements ~w(top bottom left right)
  @alignments ~w(start center end)

  @impl true
  def meta do
    %Meta{
      name: :date_picker,
      type: :form,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Enter / Space",
        description:
          "Opens the popup while the trigger button is focused. A typeable input uses the calendar icon instead."
      },
      %Meta.Keyboard{
        keys: "Typing",
        description:
          "With `typeable`, digits fill the mask and separators are inserted automatically; Backspace removes the previous digit."
      },
      %Meta.Keyboard{
        keys: "Arrow keys",
        description: "Moves between days; crosses month boundaries."
      },
      %Meta.Keyboard{
        keys: "Home / End",
        description: "Moves to the first or last day of the visible week."
      },
      %Meta.Keyboard{
        keys: "PageUp / PageDown",
        description: "Moves the visible month back or forward."
      },
      %Meta.Keyboard{
        keys: "Shift+PageUp / Shift+PageDown",
        description: "Moves the visible year back or forward."
      },
      %Meta.Keyboard{
        keys: "Enter / Space",
        description: "Selects the focused day."
      },
      %Meta.Keyboard{
        keys: "Escape",
        description: "Closes the popup and returns focus to the trigger."
      },
      %Meta.Keyboard{
        keys: "Tab / Shift+Tab",
        description: "Cycles focus through the popup controls while it is open."
      }
    ]
  end

  @impl true
  def commands do
    [
      %Meta.Command{
        name: "open",
        doc: "Opens the date picker.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "close",
        doc: "Closes the date picker.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "toggle",
        doc: "Toggles the date picker.",
        result: "`open` boolean state."
      }
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "on_change",
        source: :server,
        doc:
          "The event configured by the `on_change` attribute, pushed with `%{id, selection, values}` after a complete selection change. Requires a connected LiveView."
      },
      %Meta.Event{
        name: "fl:date_picker:change",
        source: :client,
        doc:
          "Dispatched on the root when the selection changes. Bubbles up the DOM. The event `detail` is a map with `id`, `selection`, and `values`."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    derived = derive(assigns)

    root =
      %{
        "id" => derived.id,
        "phx-hook" => "FlintUI.DatePicker",
        "data-element" => "date_picker",
        "data-part" => "root",
        "data-state" => "closed",
        "data-selection" => derived.selection,
        "data-values" => JSON.encode!(derived.values),
        "data-filled" => derived.values != [],
        "data-invalid" => derived.invalid?,
        "data-disabled" => derived.disabled,
        "data-readonly" => derived.readonly,
        "data-required" => derived.required,
        "data-format" => derived.format,
        "data-range-separator" => derived.range_separator,
        "data-count-label" => derived.count_label,
        "data-placeholder" => derived.placeholder,
        "data-close-on-select" => to_string(derived.close_on_select),
        "data-placement" => derived.placement,
        "data-align" => derived.align,
        "data-offset" => to_string(derived.offset),
        "data-indicator-position" => derived.indicator_position,
        "data-number-of-months" => to_string(derived.number_of_months),
        "data-input-format" => if(derived.typeable, do: derived.input_format),
        "data-weekday-format" => derived.weekday_format,
        "data-disabled-dates" => JSON.encode!(derived.disabled_dates)
      }
      |> Field.put_present("data-month", derived.month)
      |> Field.put_present("data-locale", derived.locale)
      |> Field.put_present("lang", derived.locale)
      |> Field.put_present("data-week-start", derived.week_start)
      |> Field.put_present("data-today", derived.today)
      |> Field.put_present("data-min", derived.min)
      |> Field.put_present("data-max", derived.max)
      |> Field.put_present("data-name", derived.name)
      |> Field.put_present("data-end-name", derived.end_name)
      |> Field.put_present("data-form", derived.form)
      |> Field.put_present("data-on-change", derived.on_change)
      |> maybe_flag("data-clearable", derived.clearable)
      |> maybe_flag("data-hide-outside-days", derived.hide_outside_days)
      |> maybe_flag("data-week-numbers", derived.week_numbers)
      |> maybe_flag("data-typeable", derived.typeable)
      |> Field.put_present("data-default-view", derived.default_view)

    %{
      root: root,
      label_group: %{"data-part" => "label_group"},
      label: %{"data-part" => "label", "id" => derived.label_id, "for" => derived.trigger_id},
      label_text: %{"data-part" => "label_text"},
      sublabel: %{"data-part" => "sublabel"},
      hint: %{"data-part" => "hint"},
      description:
        Field.put_present(%{"data-part" => "description"}, "id", derived.description_id),
      row: %{"data-part" => "row"},
      outer_prefix: slot_class(%{"data-part" => "outer_prefix"}, assigns, :outer_prefix),
      control: %{"data-part" => "control", "data-field-control" => true},
      inner_prefix: slot_class(%{"data-part" => "inner_prefix"}, assigns, :inner_prefix),
      trigger: %{
        "data-part" => "trigger",
        "id" => derived.trigger_id,
        "aria-describedby" => derived.describedby,
        "aria-invalid" => derived.invalid? && "true",
        "aria-required" => derived.required && "true",
        "aria-disabled" => (derived.readonly or derived.disabled) && "true"
      },
      value: %{
        "data-part" => "value",
        "data-placeholder" => derived.values == []
      },
      indicator: %{"data-part" => "indicator"},
      inner_suffix: slot_class(%{"data-part" => "inner_suffix"}, assigns, :inner_suffix),
      outer_suffix: slot_class(%{"data-part" => "outer_suffix"}, assigns, :outer_suffix),
      clear: %{
        "data-part" => "clear",
        "type" => "button",
        "aria-label" => derived.clear_label
      },
      inputs: %{"data-part" => "inputs"},
      input: %{"data-part" => "input"},
      content: %{
        "data-part" => "content",
        "id" => derived.content_id,
        "popover" => "manual",
        "role" => "dialog",
        "aria-labelledby" => derived.label_id || derived.aria_labelledby,
        "aria-label" =>
          if(derived.label_id || derived.aria_labelledby, do: nil, else: derived.aria_label),
        "data-state" => "closed",
        "data-side" => derived.placement,
        "data-align" => derived.align,
        "data-elevation" => true
      },
      body: %{"data-part" => "body"},
      calendar: %{
        "data-element" => "calendar",
        "data-part" => "calendar",
        "id" => "#{derived.id}-calendar",
        "phx-update" => "ignore"
      },
      header: %{"data-part" => "header"},
      presets: %{"data-part" => "presets"},
      preset: %{"data-part" => "preset", "type" => "button"},
      footer: %{"data-part" => "footer"},
      help: Field.put_present(%{"data-part" => "help"}, "id", derived.help_id),
      error: %{"data-part" => "error"},
      error_icon: %{"data-part" => "error_icon", "aria-hidden" => "true"}
    }
  end

  @doc false
  schema_attrs(:render,
    attrs: [
      %{name: :root_attrs, type: :map, default: %{}, doc: false},
      %{
        name: :id,
        type: :any,
        default: nil,
        doc: "The field id. Derived from `field` or `name`, and generated when neither is given."
      },
      %{
        name: :name,
        type: :any,
        doc:
          "The form parameter name. Derived from `field` when omitted. `multiple` appends `[]` when missing."
      },
      %{
        name: :end_name,
        type: :any,
        doc:
          "The range end form parameter name. Derived from `end_field`; required for `selection=\"range\"` when there is no `end_field`."
      },
      %{
        name: :field,
        type: Phoenix.HTML.FormField,
        doc: "A form field struct retrieved from the form, for example `@form[:starts_on]`."
      },
      %{
        name: :end_field,
        type: Phoenix.HTML.FormField,
        doc: "The end form field for `selection=\"range\"`, for example `@form[:ends_on]`."
      },
      %{
        name: :value,
        type: :any,
        doc:
          "The selected value. A `Date` or ISO string for `single`, a list for `multiple`, and a `{start, end}` tuple for `range`. Derived from the fields when omitted."
      },
      %{
        name: :selection,
        type: :string,
        default: "single",
        values: ~w(single multiple range),
        doc: "What the picker selects: `single`, `multiple`, or `range`."
      },
      %{
        name: :label,
        type: :string,
        default: nil,
        doc: "The field label, associated with the trigger."
      },
      %{
        name: :sublabel,
        type: :string,
        default: nil,
        doc: "A short qualifier shown beside the label, such as `Optional`."
      },
      %{
        name: :description,
        type: :string,
        default: nil,
        doc: "Explanatory text between the label and the control, linked with `aria-describedby`."
      },
      %{
        name: :hint,
        type: :string,
        default: nil,
        doc:
          "Hint text shown inline after the label and sublabel, at the end of the label row. It is announced with the control's name."
      },
      %{
        name: :help,
        type: :string,
        default: nil,
        doc: "Supporting text shown below the control and linked with `aria-describedby`."
      },
      %{
        name: :errors,
        type: :list,
        default: [],
        doc:
          "Error messages, as translated strings or raw `{message, options}` tuples. A field's own errors are used when `field` is given."
      },
      %{
        name: :placeholder,
        type: :string,
        default: nil,
        doc:
          "The empty-state text. Defaults to `Select a date`, `Select dates`, or `Select a date range`."
      },
      %{
        name: :format,
        type: :string,
        default: "medium",
        values: @formats,
        doc:
          "The trigger label format: `short`, `medium`, `long`, or `full`. Matches `FlintUI.Format.date/2`."
      },
      %{
        name: :range_separator,
        type: :string,
        default: " – ",
        doc: "The text between the two formatted dates in a range."
      },
      %{
        name: :count_label,
        type: :string,
        default: "%{count} dates",
        doc:
          "The multiple-selection summary. `%{count}` is replaced with the number of selected dates."
      },
      %{name: :min, type: :any, default: nil, doc: "The earliest selectable date."},
      %{name: :max, type: :any, default: nil, doc: "The latest selectable date."},
      %{
        name: :disabled_dates,
        type: :list,
        default: [],
        doc:
          "A union of disabled-date patterns: dates, `Date.Range`s, `:weekends`, `:weekdays`, `{:weekday, 1..7}`, and `{:month_day, month, day}`."
      },
      %{
        name: :locale,
        type: :string,
        default: nil,
        doc:
          "A BCP-47 locale for month and weekday labels and the trigger label. Defaults to the document language."
      },
      %{
        name: :week_start,
        type: :integer,
        default: nil,
        doc:
          "The first day of the week, from `1` (Monday) to `7` (Sunday). Defaults to the locale's first day, then Monday."
      },
      %{
        name: :weekday_format,
        type: :string,
        default: "two_letter",
        values: ~w(short narrow two_letter long),
        doc:
          "How weekday header labels are abbreviated: `two_letter` (`Su`), `short` (`Sun`), `narrow` (`S`), or `long` (`Sunday`)."
      },
      %{
        name: :today,
        type: :any,
        default: nil,
        doc: "The highlighted day. Defaults to the browser's local date."
      },
      %{
        name: :month,
        type: :any,
        default: nil,
        doc:
          "The initial displayed month. Defaults to the month of the first selected value, then the browser's current month."
      },
      %{
        name: :default_view,
        type: :string,
        default: "day",
        values: @views,
        doc: "The initial drill-down view: `day`, `month`, or `year`."
      },
      %{
        name: :hide_outside_days,
        type: :boolean,
        default: false,
        doc: "Whether to hide the adjacent-month days instead of muting them."
      },
      %{
        name: :number_of_months,
        type: :integer,
        default: 1,
        doc: "The number of consecutive day-view months shown in the popup, from `1` to `4`."
      },
      %{
        name: :week_numbers,
        type: :boolean,
        default: false,
        doc: "Whether the popup day grid shows ISO-8601 week numbers."
      },
      %{
        name: :presets,
        type: :list,
        default: [],
        doc:
          "A list of `{label, value}` presets. The value follows `selection`; a range preset is a `{start, end}` tuple."
      },
      %{
        name: :indicator_position,
        type: :string,
        default: "left",
        values: ~w(left right),
        doc:
          "The calendar icon side. `right` matches the select control, placing the icon at the end and the clear button before it."
      },
      %{
        name: :typeable,
        type: :boolean,
        default: false,
        doc:
          "Whether the trigger is a text input that accepts typed dates. The calendar icon still opens the popup. Only `selection=\"single\"` is supported."
      },
      %{
        name: :input_format,
        type: :string,
        default: "yyyy-mm-dd",
        doc:
          "The typeable input mask. `dd`, `mm`, `yyyy`, and `yy` are tokens; other characters are separators."
      },
      %{
        name: :clearable,
        type: :boolean,
        default: false,
        doc: "Whether to render a clear button while a value is selected."
      },
      %{
        name: :clear_label,
        type: :string,
        default: "Clear",
        doc: "The accessible name of the clear button."
      },
      %{
        name: :close_on_select,
        type: :boolean,
        default: true,
        doc:
          "Whether picking a date closes the popup. Multiple selection always stays open; a range closes when both endpoints are picked."
      },
      %{
        name: :placement,
        type: :string,
        default: "bottom",
        values: @placements,
        doc: "The preferred popup side. It flips when it does not fit."
      },
      %{
        name: :align,
        type: :string,
        default: "start",
        values: @alignments,
        doc: "The preferred alignment along the popup side. It shifts to stay in the viewport."
      },
      %{
        name: :offset,
        type: :integer,
        default: 4,
        doc: "The gap between the control and the popup, in pixels."
      },
      %{
        name: :form,
        type: :string,
        default: nil,
        doc: "The form id for the hidden inputs when the picker is rendered outside its form."
      },
      %{name: :disabled, type: :boolean, default: false, doc: "Whether the picker is disabled."},
      %{
        name: :readonly,
        type: :boolean,
        default: false,
        doc: "Whether the value is read-only. The trigger stays focusable and the value submits."
      },
      %{
        name: :required,
        type: :boolean,
        default: false,
        doc:
          "Whether a value is required. Exposed with `aria-required`; server validation is the source of truth."
      },
      %{
        name: :on_change,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when a complete selection changes. The payload is a map with `id`, `selection`, and `values`."
      },
      %{name: :class, type: :any, default: nil, doc: "Additional classes for the field root."},
      %{
        name: :rest,
        type: :global,
        include: ~w(autofocus aria-label aria-labelledby form),
        doc: "Additional HTML and LiveView attributes, rendered on the root element."
      }
    ],
    slots: [
      %{
        name: :inner_prefix,
        doc:
          "Content inside the control before the text. On the calendar-icon side it replaces the icon inside the opener, so keep it non-interactive; on the other side it renders as an affix.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the inner prefix wrapper."}
        ]
      },
      %{
        name: :inner_suffix,
        doc:
          "Content inside the control after the text. On the calendar-icon side it replaces the icon inside the opener, so keep it non-interactive; on the other side it renders as an affix.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the inner suffix wrapper."}
        ]
      },
      %{
        name: :outer_prefix,
        doc: "Content outside the control border, before it. It may contain interactive content.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the outer prefix wrapper."}
        ]
      },
      %{
        name: :outer_suffix,
        doc: "Content outside the control border, after it. It may contain interactive content.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the outer suffix wrapper."}
        ]
      },
      %{name: :header, doc: "Content rendered above the calendar, inside the popup."},
      %{
        name: :footer,
        doc:
          "Content rendered below the calendar, inside the popup. Use it for actions such as a `Done` button."
      },
      %{
        name: :day,
        doc: "Server-rendered content for a specific date in the popup calendar.",
        attrs: [
          %{name: :date, type: :any, required: true, doc: "The date whose day cell is replaced."}
        ]
      }
    ]
  )

  @impl true
  def render(assigns) do
    assigns = prepare(assigns)

    ~H"""
    <% inner_prefix = render_slot(@inner_prefix) %>
    <% inner_suffix = render_slot(@inner_suffix) %>
    <% outer_prefix = render_slot(@outer_prefix) %>
    <% outer_suffix = render_slot(@outer_suffix) %>
    <% prefix_standalone = present?(inner_prefix) and @indicator_position != "left" %>
    <% suffix_standalone = present?(inner_suffix) and @indicator_position != "right" %>

    <div {@rest} {@flint_parts[:root]} {@root_attrs} class={@class}>
      <div :if={@label || @sublabel || @hint || @description} {@flint_parts[:label_group]}>
        <label :if={@label || @sublabel || @hint} {@flint_parts[:label]}>
          <span {@flint_parts[:label_text]}>
            <span :if={@label}>{@label}</span>
            <span :if={@sublabel} {@flint_parts[:sublabel]}>{@sublabel}</span>
            <span :if={@hint} {@flint_parts[:hint]}>{@hint}</span>
          </span>
        </label>

        <p :if={@description} {@flint_parts[:description]}>{@description}</p>
      </div>

      <div {@flint_parts[:row]}>
        <span :if={present?(outer_prefix)} {@flint_parts[:outer_prefix]}>{outer_prefix}</span>

        <div {@flint_parts[:control]}>
          <button
            :if={@typeable and @indicator_position == "left"}
            {@flint_parts[:indicator]}
            type="button"
            aria-haspopup="dialog"
            aria-expanded="false"
            aria-controls={"#{@id}-content"}
            aria-label="Open calendar"
            aria-disabled={@readonly}
            disabled={@disabled}
          >
            <span :if={present?(inner_prefix)} {@flint_parts[:inner_prefix]}>
              {inner_prefix}
            </span>
            <.calendar_icon :if={not present?(inner_prefix)} />
          </button>

          <span
            :if={prefix_standalone}
            {@flint_parts[:inner_prefix]}
          >
            {inner_prefix}
          </span>

          <input
            :if={@typeable}
            {@flint_parts[:trigger]}
            type="text"
            value={@input_value}
            placeholder={@input_format}
            inputmode="numeric"
            autocomplete="off"
            spellcheck="false"
            readonly={@readonly}
            disabled={@disabled}
            aria-label={@aria_label}
            aria-labelledby={@aria_labelledby}
            autofocus={Field.rest_attr(@rest, :autofocus)}
          />

          <button
            :if={not @typeable}
            {@flint_parts[:trigger]}
            type="button"
            aria-haspopup="dialog"
            aria-expanded="false"
            aria-controls={"#{@id}-content"}
            aria-label={@aria_label}
            aria-labelledby={@aria_labelledby}
            disabled={@disabled}
            autofocus={Field.rest_attr(@rest, :autofocus)}
          >
            <span
              :if={@indicator_position == "left"}
              {@flint_parts[:indicator]}
              aria-hidden="true"
            >
              <span :if={present?(inner_prefix)} {@flint_parts[:inner_prefix]}>
                {inner_prefix}
              </span>
              <.calendar_icon :if={not present?(inner_prefix)} />
            </span>
            <span {@flint_parts[:value]}>{@value_label}</span>
          </button>

          <span :if={suffix_standalone} {@flint_parts[:inner_suffix]}>{inner_suffix}</span>

          <button :if={@clearable} {@flint_parts[:clear]} hidden={@values == [] or @disabled}>
            <svg viewBox="0 0 24 24" fill="none" width="14" height="14" aria-hidden="true">
              <path
                d="M6 6l12 12M18 6L6 18"
                stroke="currentColor"
                stroke-linecap="round"
                stroke-width="2"
              />
            </svg>
          </button>

          <span
            :if={not @typeable and @indicator_position == "right"}
            {@flint_parts[:indicator]}
            aria-hidden="true"
          >
            <span :if={present?(inner_suffix)} {@flint_parts[:inner_suffix]}>
              {inner_suffix}
            </span>
            <.calendar_icon :if={not present?(inner_suffix)} />
          </span>

          <button
            :if={@typeable and @indicator_position == "right"}
            {@flint_parts[:indicator]}
            type="button"
            aria-haspopup="dialog"
            aria-expanded="false"
            aria-controls={"#{@id}-content"}
            aria-label="Open calendar"
            aria-disabled={@readonly}
            disabled={@disabled}
          >
            <span :if={present?(inner_suffix)} {@flint_parts[:inner_suffix]}>
              {inner_suffix}
            </span>
            <.calendar_icon :if={not present?(inner_suffix)} />
          </button>
        </div>

        <span :if={present?(outer_suffix)} {@flint_parts[:outer_suffix]}>{outer_suffix}</span>
      </div>

      <div {@flint_parts[:inputs]}>
        <%= for input <- @hidden_inputs do %>
          <input
            type="hidden"
            data-part="input"
            data-role={input.role}
            name={input.name}
            value={input.value}
            form={@form}
            disabled={@disabled}
          />
        <% end %>
      </div>

      <template :for={day <- @day} data-day-content data-date={Values.iso(day.date, :day)}>
        {render_slot(day)}
      </template>

      <div {@flint_parts[:content]}>
        <div :if={@header != []} {@flint_parts[:header]}>{render_slot(@header)}</div>

        <div {@flint_parts[:body]}>
          <div {@flint_parts[:calendar]}></div>

          <div :if={@presets != []} {@flint_parts[:presets]}>
            <button
              :for={preset <- @presets}
              {@flint_parts[:preset]}
              data-values={JSON.encode!(preset.values)}
            >
              {preset.label}
            </button>
          </div>
        </div>

        <div :if={@footer != []} {@flint_parts[:footer]}>{render_slot(@footer)}</div>
      </div>

      <p :if={@help} {@flint_parts[:help]}>{@help}</p>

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

  defp calendar_icon(assigns) do
    ~H"""
    <svg viewBox="0 0 24 24" fill="none" width="16" height="16" focusable="false">
      <rect
        x="3"
        y="5"
        width="18"
        height="16"
        rx="2"
        stroke="currentColor"
        stroke-width="2"
      />
      <path d="M8 3v4M16 3v4M3 10h18" stroke="currentColor" stroke-width="2" />
    </svg>
    """
  end

  defp prepare(assigns) do
    derived = derive(assigns)
    values = derived.values

    assigns
    |> assign(
      selection: derived.selection,
      values: values,
      value_label: derived.value_label,
      input_value: derived.input_value,
      typeable: derived.typeable,
      input_format: derived.input_format,
      placeholder: derived.placeholder,
      label: derived.label,
      sublabel: derived.sublabel,
      description: derived.description,
      help: derived.help,
      errors: derived.errors,
      invalid: derived.invalid?,
      disabled: derived.disabled,
      readonly: derived.readonly,
      required: derived.required,
      clearable: derived.clearable,
      indicator_position: derived.indicator_position,
      presets: derived.presets,
      hidden_inputs: hidden_inputs(derived),
      format: derived.format,
      locale: derived.locale,
      aria_label: derived.aria_label,
      aria_labelledby: derived.aria_labelledby,
      id: derived.id,
      form: derived.form,
      rest: Map.get(assigns, :rest, %{}),
      root_attrs: Map.get(assigns, :root_attrs, %{})
    )
  end

  defp derive(assigns) do
    selection = Values.selection!(Map.get(assigns, :selection, "single"))
    values = values_of(assigns, selection)
    min = Values.iso(Map.get(assigns, :min), :min)
    max = Values.iso(Map.get(assigns, :max), :max)
    locale = Map.get(assigns, :locale)
    format = Values.format!(Map.get(assigns, :format, "medium"))
    typeable = Map.get(assigns, :typeable, false)
    validate_typeable!(selection, typeable)
    input_format = input_format(assigns, typeable)
    id = derived_id(assigns, selection)
    errors = errors_of(assigns)
    invalid? = errors != []
    label = Map.get(assigns, :label)
    description_id = Field.description_id(id, Map.get(assigns, :description))
    help_id = Field.help_id(id, Map.get(assigns, :help))

    describedby =
      Field.described_by(Map.get(assigns, :rest, %{}), [
        description_id,
        help_id | Field.error_ids(id, errors)
      ])

    month =
      Values.month(Map.get(assigns, :month), :month) ||
        case values do
          [first | _] -> Values.month(first, :value)
          [] -> nil
        end

    %{
      selection: selection,
      values: values,
      id: id,
      label_id: if(Field.present?(label), do: "#{id}-label"),
      trigger_id: "#{id}-trigger",
      content_id: "#{id}-content",
      description_id: description_id,
      help_id: help_id,
      describedby: if(describedby == "", do: nil, else: describedby),
      label: label,
      sublabel: Map.get(assigns, :sublabel),
      hint: Map.get(assigns, :hint),
      description: Map.get(assigns, :description),
      help: Map.get(assigns, :help),
      errors: errors,
      invalid?: invalid?,
      name: normalized_name(assigns, selection),
      end_name: range_end_name(assigns, selection),
      form: Map.get(assigns, :form) || Field.rest_attr(Map.get(assigns, :rest, %{}), :form),
      value_label:
        value_label(values, selection, Map.get(assigns, :format, "medium"), locale, assigns),
      input_value: typeable && input_value(values, input_format),
      placeholder: placeholder(assigns, selection),
      input_format: input_format,
      typeable: typeable,
      format: format,
      range_separator: Map.get(assigns, :range_separator, " – "),
      count_label: Map.get(assigns, :count_label, "%{count} dates"),
      min: min,
      max: max,
      month: month && Date.to_iso8601(month),
      today: Values.iso(Map.get(assigns, :today), :today),
      week_start: Values.week_start(Map.get(assigns, :week_start)),
      weekday_format: Values.weekday_format!(Map.get(assigns, :weekday_format, "two_letter")),
      disabled_dates: Values.disabled_dates(Map.get(assigns, :disabled_dates)),
      hide_outside_days: Map.get(assigns, :hide_outside_days, false),
      number_of_months: number_of_months(assigns),
      week_numbers: Map.get(assigns, :week_numbers, false),
      default_view: default_view(assigns),
      presets: presets_of(assigns, selection),
      clearable: Map.get(assigns, :clearable, false),
      clear_label: Map.get(assigns, :clear_label, "Clear"),
      close_on_select: Map.get(assigns, :close_on_select, true),
      placement: placement(assigns),
      align: align(assigns),
      offset: Map.get(assigns, :offset, 4),
      indicator_position: indicator_position(assigns),
      disabled: Map.get(assigns, :disabled, false),
      readonly: Map.get(assigns, :readonly, false),
      required: Map.get(assigns, :required, false),
      on_change: Map.get(assigns, :on_change),
      locale: locale,
      aria_label: Field.rest_attr(Map.get(assigns, :rest, %{}), :"aria-label"),
      aria_labelledby: Field.rest_attr(Map.get(assigns, :rest, %{}), :"aria-labelledby")
    }
  end

  defp derived_id(assigns, _selection) do
    case Map.get(assigns, :id) do
      id when is_binary(id) and id != "" ->
        id

      _ ->
        case field_id(assigns) do
          id when is_binary(id) and id != "" -> id
          _ -> name_id(assigns) || API.use_id("fl-date-picker")
        end
    end
  end

  defp field_id(%{field: %Phoenix.HTML.FormField{id: id}}), do: id
  defp field_id(_assigns), do: nil

  defp name_id(assigns) do
    case normalized_name(assigns, Map.get(assigns, :selection, "single")) do
      nil ->
        nil

      name ->
        case name |> String.replace(~r/[^A-Za-z0-9_-]+/, "-") |> String.trim("-") do
          "" -> nil
          slug -> "fl-date-picker-" <> slug
        end
    end
  end

  defp normalized_name(assigns, selection) do
    name = Map.get(assigns, :name) || field_name(assigns)

    case name do
      nil ->
        nil

      name ->
        name = to_string(name)

        if selection == "multiple" and not String.ends_with?(name, "[]") do
          name <> "[]"
        else
          name
        end
    end
  end

  defp field_name(%{field: %Phoenix.HTML.FormField{name: name}}), do: name
  defp field_name(_assigns), do: nil

  defp range_end_name(assigns, "range") do
    end_name = Map.get(assigns, :end_name) || end_field_name(assigns)

    if is_nil(end_name) do
      raise ArgumentError,
            "expected :end_name (or :end_field) for `selection=\"range\"`, " <>
              "because the range submits two form parameters"
    end

    to_string(end_name)
  end

  defp range_end_name(_assigns, _selection), do: nil

  defp end_field_name(%{end_field: %Phoenix.HTML.FormField{name: name}}), do: name
  defp end_field_name(_assigns), do: nil

  defp values_of(assigns, selection) do
    value = value_of(assigns, selection)
    Values.values(value, selection, :value)
  end

  defp value_of(assigns, "range") do
    case Map.fetch(assigns, :value) do
      {:ok, value} when not is_nil(value) ->
        value

      _ ->
        {field_value(assigns, :field), field_value(assigns, :end_field)}
    end
  end

  defp value_of(assigns, _selection) do
    case Map.fetch(assigns, :value) do
      {:ok, value} when not is_nil(value) -> value
      _ -> field_value(assigns, :field)
    end
  end

  defp field_value(assigns, key) do
    case Map.get(assigns, key) do
      %Phoenix.HTML.FormField{value: value} -> value
      _ -> nil
    end
  end

  defp errors_of(assigns) do
    field_errors =
      case Map.get(assigns, :field) do
        %Phoenix.HTML.FormField{} = field ->
          if Phoenix.Component.used_input?(field),
            do: Field.translate_errors(field.errors),
            else: []

        _ ->
          []
      end

    end_errors =
      case Map.get(assigns, :end_field) do
        %Phoenix.HTML.FormField{} = field ->
          if Phoenix.Component.used_input?(field),
            do: Field.translate_errors(field.errors),
            else: []

        _ ->
          []
      end

    case field_errors ++ end_errors do
      [] -> Field.translate_errors(Map.get(assigns, :errors) || [])
      errors -> errors
    end
  end

  defp placeholder(assigns, selection) do
    Map.get(assigns, :placeholder) ||
      case selection do
        "multiple" -> "Select dates"
        "range" -> "Select a date range"
        _ -> "Select a date"
      end
  end

  defp value_label(values, selection, format, locale, assigns) do
    case {selection, values} do
      {_selection, []} ->
        placeholder(assigns, selection)

      {"multiple", values} ->
        count_label = Map.get(assigns, :count_label, "%{count} dates")
        String.replace(count_label, "%{count}", Integer.to_string(length(values)))

      {"range", values} ->
        separator = Map.get(assigns, :range_separator, " – ")

        values
        |> Enum.map(&Values.format_date(&1, format, locale))
        |> Enum.join(separator)

      {_selection, [value | _]} ->
        Values.format_date(value, format, locale)
    end
  end

  defp presets_of(assigns, selection) do
    assigns
    |> Map.get(:presets, [])
    |> Enum.map(fn
      {label, value} ->
        preset(label, value, selection)

      %{label: label, value: value} ->
        preset(label, value, selection)

      value ->
        raise ArgumentError,
              "expected :presets to be a list of `{label, value}` pairs, got: #{inspect(value)}"
    end)
  end

  defp preset(label, value, selection) do
    values = Values.values(value, selection, :presets)

    if selection == "range" and length(values) != 2 do
      raise ArgumentError,
            "expected a range preset to provide both `{start, end}` dates, " <>
              "got: #{inspect(value)}"
    end

    %{label: label, values: values}
  end

  defp hidden_inputs(derived) do
    values = derived.values

    case derived.selection do
      "range" ->
        {start_value, end_value} =
          if length(values) == 2 do
            {Enum.at(values, 0), Enum.at(values, 1)}
          else
            {"", ""}
          end

        [
          %{role: "start", name: derived.name, value: start_value},
          %{role: "end", name: derived.end_name, value: end_value}
        ]

      "multiple" ->
        if values == [] do
          [%{role: nil, name: derived.name, value: ""}]
        else
          Enum.map(values, &%{role: nil, name: derived.name, value: &1})
        end

      _single ->
        [%{role: nil, name: derived.name, value: Enum.at(values, 0) || ""}]
    end
  end

  defp input_format(_assigns, false), do: nil

  defp input_format(assigns, true) do
    format = Map.get(assigns, :input_format) || "yyyy-mm-dd"

    if not is_binary(format) do
      raise ArgumentError,
            "expected :input_format to be a string, got: #{inspect(format)}"
    end

    year_count = count_token(format, "yyyy")
    rest = String.replace(format, "yyyy", "")
    short_year_count = count_token(rest, "yy")
    day_count = count_token(format, "dd")
    month_count = count_token(format, "mm")

    if day_count == 1 and month_count == 1 and year_count + short_year_count == 1 do
      format
    else
      raise ArgumentError,
            "expected :input_format to contain one `dd`, one `mm`, and one `yyyy` or `yy`, " <>
              "got: #{inspect(format)}"
    end
  end

  defp count_token(value, token) when is_binary(value) do
    value |> String.split(token) |> length() |> Kernel.-(1)
  end

  defp count_token(_value, _token), do: 0

  defp validate_typeable!("single", _typeable), do: :ok

  defp validate_typeable!(selection, true) do
    raise ArgumentError,
          "expected :typeable to be used with `selection=\"single\"`, " <>
            "got selection: #{inspect(selection)}"
  end

  defp validate_typeable!(_selection, _typeable), do: :ok

  defp input_value([], _format), do: ""

  defp input_value([iso | _], format) do
    date = Values.date(iso, :value)
    year = Integer.to_string(date.year)
    short_year = String.slice(String.pad_leading(year, 4, "0"), 2, 2)

    format
    |> String.replace("yyyy", String.pad_leading(year, 4, "0"))
    |> String.replace("yy", short_year)
    |> String.replace("mm", String.pad_leading(Integer.to_string(date.month), 2, "0"))
    |> String.replace("dd", String.pad_leading(Integer.to_string(date.day), 2, "0"))
  end

  defp number_of_months(assigns) do
    months = Map.get(assigns, :number_of_months, 1)

    if is_integer(months) and months in 1..4 do
      months
    else
      raise ArgumentError,
            "expected :number_of_months to be an integer from 1 to 4, got: #{inspect(months)}"
    end
  end

  defp default_view(assigns) do
    view = Map.get(assigns, :default_view, "day")

    if view in @views do
      view
    else
      raise ArgumentError,
            "expected :default_view to be one of #{inspect(@views)}, got: #{inspect(view)}"
    end
  end

  defp indicator_position(assigns) do
    position = Map.get(assigns, :indicator_position, "left")

    if position not in ["left", "right"] do
      raise ArgumentError,
            "expected :indicator_position to be \"left\" or \"right\", got: #{inspect(position)}"
    end

    position
  end

  defp placement(assigns) do
    value = Map.get(assigns, :placement, "bottom")

    if value in @placements do
      value
    else
      raise ArgumentError,
            "expected :placement to be one of #{inspect(@placements)}, got: #{inspect(value)}"
    end
  end

  defp align(assigns) do
    value = Map.get(assigns, :align, "start")

    if value in @alignments do
      value
    else
      raise ArgumentError,
            "expected :align to be one of #{inspect(@alignments)}, got: #{inspect(value)}"
    end
  end

  defp maybe_flag(attrs, _key, value) when value in [false, nil], do: attrs
  defp maybe_flag(attrs, key, _value), do: Map.put(attrs, key, true)

  defp slot_class(attrs, assigns, slot) do
    case Map.get(assigns, slot) do
      [entry | _] -> Field.put_present(attrs, "class", Map.get(entry, :class))
      _ -> attrs
    end
  end

  defp present?(nil), do: false

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end

  @doc """
  Opens the date picker with the given DOM id from a `Phoenix.LiveView.JS`
  command.
  """
  def open_date_picker(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :date_picker, id, :open)
  end

  @doc "Closes the date picker with the given DOM id from a `Phoenix.LiveView.JS` command."
  def close_date_picker(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :date_picker, id, :close)
  end

  @doc "Toggles the date picker with the given DOM id from a `Phoenix.LiveView.JS` command."
  def toggle_date_picker(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :date_picker, id, :toggle)
  end
end
