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
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "[data-element]",
          value: "date_picker",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "The field root. It carries the client configuration."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description:
            "The field id, derived from `field` or `name` and generated when neither is given."
        },
        %Meta.PartAttr{
          name: "phx-hook",
          value: ~s("FlintUI.DatePicker"),
          description:
            "Attaches the hook that opens the popup, renders the calendar, and syncs the inputs."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("open" | "closed"),
          description: "The popup state, managed by the hook."
        },
        %Meta.PartAttr{
          name: "[data-selection]",
          value: ~s("single" | "multiple" | "range"),
          description: "What the picker selects."
        },
        %Meta.PartAttr{
          name: "[data-values]",
          value: "JSON array",
          description: "The selected ISO dates, used by the hook to reconcile with the server."
        },
        %Meta.PartAttr{
          name: "[data-filled]",
          value: "boolean",
          description: "Present when at least one date is selected."
        },
        %Meta.PartAttr{
          name: "[data-invalid]",
          value: "boolean",
          description: "Present when the field has at least one error."
        },
        %Meta.PartAttr{
          name: "[data-disabled]",
          value: "boolean",
          description: "Present when the picker is disabled."
        },
        %Meta.PartAttr{
          name: "[data-readonly]",
          value: "boolean",
          description: "Present when the picker is read-only."
        },
        %Meta.PartAttr{
          name: "[data-required]",
          value: "boolean",
          description: "Present when the picker is required."
        },
        %Meta.PartAttr{
          name: "[data-placement]",
          value: ~s("top" | "bottom" | "left" | "right"),
          description: "The preferred popup side."
        },
        %Meta.PartAttr{
          name: "[data-align]",
          value: ~s("start" | "center" | "end"),
          description: "The preferred alignment along the popup side."
        },
        %Meta.PartAttr{
          name: "[data-offset]",
          value: "number",
          description: "The gap between the control and the popup, in pixels."
        },
        %Meta.PartAttr{
          name: "[data-indicator-position]",
          value: ~s("left" | "right"),
          description: "Which side of the field shows the calendar icon."
        },
        %Meta.PartAttr{
          name: "[data-number-of-months]",
          value: "1..4",
          description: "The number of consecutive day-view months shown in the popup."
        },
        %Meta.PartAttr{
          name: "[data-week-numbers]",
          value: "boolean",
          description: "Present when the popup calendar shows ISO-8601 week numbers."
        },
        %Meta.PartAttr{
          name: "[data-weekday-format]",
          value: "short | narrow | two_letter | long",
          description: "How weekday header labels in the popup calendar are abbreviated."
        },
        %Meta.PartAttr{
          name: "[data-typeable]",
          value: "boolean",
          description: "Present when the field is a text input instead of a button."
        },
        %Meta.PartAttr{
          name: "[data-input-format]",
          value: "string",
          description: "The typeable input mask, when `typeable` is set."
        },
        %Meta.PartAttr{
          name: "[data-input-invalid]",
          value: "boolean",
          description: "Present when the typed text is not a selectable date."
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
          description: "The field label, associated with the trigger."
        },
        %Meta.PartAttr{
          name: "for",
          value: "string",
          description: "The trigger id."
        }
      ],
      label_text: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "label_text",
          description: "The label and sublabel row."
        }
      ],
      sublabel: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "sublabel",
          description: "A short muted qualifier shown after the label."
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
          description: "Explanatory text linked with `aria-describedby`."
        }
      ],
      row: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "row",
          description:
            "The control row that holds the outer prefix and suffix around the bordered control."
        }
      ],
      outer_prefix: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "outer_prefix",
          description: "Content outside the control border, before it."
        }
      ],
      control: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "control",
          description: "The bordered field control, rendered as a row."
        },
        %Meta.PartAttr{
          name: "[data-field-control]",
          value: "boolean",
          description: "Opts the control into the shared field primitive."
        }
      ],
      inner_prefix: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "inner_prefix",
          description:
            "Content inside the control before the text. On the icon side it sits inside the opener and replaces the calendar icon."
        }
      ],
      trigger: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "trigger",
          description: "The button or text input at the center of the control."
        },
        %Meta.PartAttr{
          name: "type",
          value: ~s("button" | "text"),
          description: "A button normally, or a text input when `typeable` is set."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "`<field id>-trigger`; the label points at it."
        },
        %Meta.PartAttr{
          name: "aria-describedby",
          value: "string",
          description: "The description, help, and error message ids."
        },
        %Meta.PartAttr{
          name: "aria-invalid",
          value: ~s("true"),
          description: "Set when the field has errors."
        },
        %Meta.PartAttr{
          name: "aria-required",
          value: ~s("true"),
          description: "Set when the field is required."
        }
      ],
      value: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "value",
          description: "The formatted selection, or the placeholder."
        },
        %Meta.PartAttr{
          name: "[data-placeholder]",
          value: "boolean",
          description: "Present while the placeholder is shown."
        }
      ],
      indicator: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "indicator",
          description:
            "The calendar icon. With `typeable` it is a button that opens the popup; otherwise it is decorative inside the trigger."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: ~s("true"),
          description: "Set only when the indicator is decorative."
        },
        %Meta.PartAttr{
          name: "aria-haspopup",
          value: ~s("dialog"),
          description: "Set when the indicator is a button that opens the popup."
        },
        %Meta.PartAttr{
          name: "aria-expanded",
          value: ~s("true" | "false"),
          description: "The popup state, managed by the hook."
        },
        %Meta.PartAttr{
          name: "aria-controls",
          value: "string",
          description: "The popup content id."
        }
      ],
      inner_suffix: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "inner_suffix",
          description:
            "Content inside the control after the text. On the icon side it sits inside the opener and replaces the calendar icon."
        }
      ],
      clear: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "clear",
          description: "The clear button, shown while a value is selected."
        },
        %Meta.PartAttr{
          name: "type",
          value: ~s("button"),
          description: "The clear button never submits the form."
        }
      ],
      outer_suffix: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "outer_suffix",
          description: "Content outside the control border, after it."
        }
      ],
      inputs: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "inputs",
          description: "The container the hook rebuilds with the hidden form inputs."
        }
      ],
      input: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "input",
          description: "One hidden input that carries a canonical ISO date."
        },
        %Meta.PartAttr{
          name: "[data-role]",
          value: ~s("start" | "end"),
          description: "The endpoint role for a range."
        }
      ],
      content: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "content",
          description: "The popup dialog, rendered in the browser top layer."
        },
        %Meta.PartAttr{
          name: "role",
          value: ~s("dialog"),
          description: "The popup is a non-modal dialog."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("open" | "closed"),
          description: "The popup state."
        },
        %Meta.PartAttr{
          name: "[data-side]",
          value: ~s("top" | "bottom" | "left" | "right"),
          description: "The resolved side after collision handling."
        },
        %Meta.PartAttr{
          name: "[data-align]",
          value: ~s("start" | "center" | "end"),
          description: "The resolved alignment after collision handling."
        }
      ],
      body: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "body",
          description: "The row that lays out the calendar and the presets."
        }
      ],
      calendar: [
        %Meta.PartAttr{
          name: "[data-element]",
          value: "calendar",
          description: "The calendar grid mounted inside the popup. It shares the calendar parts."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "calendar",
          description: "The mount point the hook fills with the calendar grid."
        }
      ],
      day_content: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "day-content",
          description: "The wrapper around server-rendered content from the `:day` slot."
        }
      ],
      header: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "header",
          description: "Custom content above the calendar, rendered from the `:header` slot."
        }
      ],
      presets: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "presets",
          description: "The preset sidebar."
        }
      ],
      preset: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "preset",
          description: "One preset button."
        },
        %Meta.PartAttr{
          name: "[data-values]",
          value: "JSON array",
          description: "The ISO dates the preset selects."
        }
      ],
      footer: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "footer",
          description: "Custom content below the calendar, rendered from the `:footer` slot."
        }
      ],
      help: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "help",
          description: "Supporting text linked with `aria-describedby`."
        }
      ],
      error: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "error",
          description: "One error message."
        }
      ],
      error_icon: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "error_icon",
          description: "The decorative warning icon that precedes each error."
        }
      ]
    ]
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
  def states do
    [
      %Meta.State{
        name: "open",
        description: "The popup is open.",
        selector: ~s([data-element="date_picker"][data-state="open"])
      },
      %Meta.State{
        name: "closed",
        description: "The popup is closed.",
        selector: ~s([data-element="date_picker"][data-state="closed"])
      },
      %Meta.State{
        name: "filled",
        description: "At least one date is selected.",
        selector: ~s([data-element="date_picker"][data-filled])
      },
      %Meta.State{
        name: "invalid",
        description: "The field has at least one error.",
        selector: ~s([data-element="date_picker"][data-invalid])
      },
      %Meta.State{
        name: "disabled",
        description: "The picker is disabled.",
        selector: ~s([data-element="date_picker"][data-disabled])
      },
      %Meta.State{
        name: "readonly",
        description: "The picker is read-only.",
        selector: ~s([data-element="date_picker"][data-readonly])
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
        name: "fl:date_picker:open",
        source: :client,
        doc:
          "Client command event that opens the picker. Dispatch it with `open_date_picker/2` or `Phoenix.LiveView.JS.dispatch/3`. Carries no payload."
      },
      %Meta.Event{
        name: "fl:date_picker:close",
        source: :client,
        doc:
          "Client command event that closes the picker. Dispatch it with `close_date_picker/2` or `Phoenix.LiveView.JS.dispatch/3`. Carries no payload."
      },
      %Meta.Event{
        name: "fl:date_picker:toggle",
        source: :client,
        doc:
          "Client command event that toggles the picker. Dispatch it with `toggle_date_picker/2` or `Phoenix.LiveView.JS.dispatch/3`. Carries no payload."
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
  attr :flint_parts, :map, default: nil, doc: false

  attr :root_attrs, :map, default: %{}, doc: false

  attr :id, :any,
    default: nil,
    doc: "The field id. Derived from `field` or `name`, and generated when neither is given."

  attr :name, :any,
    doc:
      "The form parameter name. Derived from `field` when omitted. `multiple` appends `[]` when missing."

  attr :end_name, :any,
    doc:
      "The range end form parameter name. Derived from `end_field`; required for `selection=\"range\"` when there is no `end_field`."

  attr :field, Phoenix.HTML.FormField,
    doc: "A form field struct retrieved from the form, for example `@form[:starts_on]`."

  attr :end_field, Phoenix.HTML.FormField,
    doc: "The end form field for `selection=\"range\"`, for example `@form[:ends_on]`."

  attr :value, :any,
    doc:
      "The selected value. A `Date` or ISO string for `single`, a list for `multiple`, and a `{start, end}` tuple for `range`. Derived from the fields when omitted."

  attr :selection, :string,
    default: "single",
    values: ~w(single multiple range),
    doc: "What the picker selects: `single`, `multiple`, or `range`."

  attr :label, :string, default: nil, doc: "The field label, associated with the trigger."

  attr :sublabel, :string,
    default: nil,
    doc: "A short qualifier shown beside the label, such as `Optional`."

  attr :description, :string,
    default: nil,
    doc: "Explanatory text between the label and the control, linked with `aria-describedby`."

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

  attr :placeholder, :string,
    default: nil,
    doc:
      "The empty-state text. Defaults to `Select a date`, `Select dates`, or `Select a date range`."

  attr :format, :string,
    default: "medium",
    values: @formats,
    doc:
      "The trigger label format: `short`, `medium`, `long`, or `full`. Matches `FlintUI.Format.date/2`."

  attr :range_separator, :string,
    default: " – ",
    doc: "The text between the two formatted dates in a range."

  attr :count_label, :string,
    default: "%{count} dates",
    doc:
      "The multiple-selection summary. `%{count}` is replaced with the number of selected dates."

  attr :min, :any, default: nil, doc: "The earliest selectable date."

  attr :max, :any, default: nil, doc: "The latest selectable date."

  attr :disabled_dates, :list,
    default: [],
    doc:
      "A union of disabled-date patterns: dates, `Date.Range`s, `:weekends`, `:weekdays`, `{:weekday, 1..7}`, and `{:month_day, month, day}`."

  attr :locale, :string,
    default: nil,
    doc:
      "A BCP-47 locale for month and weekday labels and the trigger label. Defaults to the document language."

  attr :week_start, :integer,
    default: nil,
    doc:
      "The first day of the week, from `1` (Monday) to `7` (Sunday). Defaults to the locale's first day, then Monday."

  attr :weekday_format, :string,
    default: "two_letter",
    values: ~w(short narrow two_letter long),
    doc:
      "How weekday header labels are abbreviated: `two_letter` (`Su`), `short` (`Sun`), `narrow` (`S`), or `long` (`Sunday`)."

  attr :today, :any,
    default: nil,
    doc: "The highlighted day. Defaults to the browser's local date."

  attr :month, :any,
    default: nil,
    doc:
      "The initial displayed month. Defaults to the month of the first selected value, then the browser's current month."

  attr :default_view, :string,
    default: "day",
    values: @views,
    doc: "The initial drill-down view: `day`, `month`, or `year`."

  attr :hide_outside_days, :boolean,
    default: false,
    doc: "Whether to hide the adjacent-month days instead of muting them."

  attr :number_of_months, :integer,
    default: 1,
    doc: "The number of consecutive day-view months shown in the popup, from `1` to `4`."

  attr :week_numbers, :boolean,
    default: false,
    doc: "Whether the popup day grid shows ISO-8601 week numbers."

  attr :presets, :list,
    default: [],
    doc:
      "A list of `{label, value}` presets. The value follows `selection`; a range preset is a `{start, end}` tuple."

  attr :indicator_position, :string,
    default: "left",
    values: ~w(left right),
    doc:
      "The calendar icon side. `right` matches the select control, placing the icon at the end and the clear button before it."

  attr :typeable, :boolean,
    default: false,
    doc:
      "Whether the trigger is a text input that accepts typed dates. The calendar icon still opens the popup. Only `selection=\"single\"` is supported."

  attr :input_format, :string,
    default: "yyyy-mm-dd",
    doc:
      "The typeable input mask. `dd`, `mm`, `yyyy`, and `yy` are tokens; other characters are separators."

  attr :clearable, :boolean,
    default: false,
    doc: "Whether to render a clear button while a value is selected."

  attr :clear_label, :string, default: "Clear", doc: "The accessible name of the clear button."

  attr :close_on_select, :boolean,
    default: true,
    doc:
      "Whether picking a date closes the popup. Multiple selection always stays open; a range closes when both endpoints are picked."

  attr :placement, :string,
    default: "bottom",
    values: @placements,
    doc: "The preferred popup side. It flips when it does not fit."

  attr :align, :string,
    default: "start",
    values: @alignments,
    doc: "The preferred alignment along the popup side. It shifts to stay in the viewport."

  attr :offset, :integer,
    default: 4,
    doc: "The gap between the control and the popup, in pixels."

  attr :form, :string,
    default: nil,
    doc: "The form id for the hidden inputs when the picker is rendered outside its form."

  attr :disabled, :boolean, default: false, doc: "Whether the picker is disabled."

  attr :readonly, :boolean,
    default: false,
    doc: "Whether the value is read-only. The trigger stays focusable and the value submits."

  attr :required, :boolean,
    default: false,
    doc:
      "Whether a value is required. Exposed with `aria-required`; server validation is the source of truth."

  attr :on_change, :string,
    default: nil,
    doc:
      "The server event pushed when a complete selection changes. The payload is a map with `id`, `selection`, and `values`."

  attr :class, :any, default: nil, doc: "Additional classes for the field root."

  attr :rest, :global,
    include: ~w(autofocus aria-label aria-labelledby form),
    doc: "Additional HTML and LiveView attributes, rendered on the root element."

  slot :inner_prefix,
    doc:
      "Content inside the control before the text. On the calendar-icon side it replaces the icon inside the opener, so keep it non-interactive; on the other side it renders as an affix." do
    attr :class, :any, doc: "Additional classes for the inner prefix wrapper."
  end

  slot :inner_suffix,
    doc:
      "Content inside the control after the text. On the calendar-icon side it replaces the icon inside the opener, so keep it non-interactive; on the other side it renders as an affix." do
    attr :class, :any, doc: "Additional classes for the inner suffix wrapper."
  end

  slot :outer_prefix,
    doc: "Content outside the control border, before it. It may contain interactive content." do
    attr :class, :any, doc: "Additional classes for the outer prefix wrapper."
  end

  slot :outer_suffix,
    doc: "Content outside the control border, after it. It may contain interactive content." do
    attr :class, :any, doc: "Additional classes for the outer suffix wrapper."
  end

  slot :header, doc: "Content rendered above the calendar, inside the popup."

  slot :footer,
    doc:
      "Content rendered below the calendar, inside the popup. Use it for actions such as a `Done` button."

  slot :day, doc: "Server-rendered content for a specific date in the popup calendar." do
    attr :date, :any, required: true, doc: "The date whose day cell is replaced."
  end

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
  def open_date_picker(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:date_picker:open", to: "##{id}")
  end

  @doc "Closes the date picker with the given DOM id from a `Phoenix.LiveView.JS` command."
  def close_date_picker(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:date_picker:close", to: "##{id}")
  end

  @doc "Toggles the date picker with the given DOM id from a `Phoenix.LiveView.JS` command."
  def toggle_date_picker(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:date_picker:toggle", to: "##{id}")
  end
end
