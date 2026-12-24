defmodule FlintUI.Base.Calendar do
  @moduledoc """
  Renders an inline calendar for selecting one date, several dates, or a date
  range.

  The calendar is the grid behind `<.date_picker>`; it has no field chrome, no
  popup, and no hidden inputs. It is controlled by `value` and reports changes
  through `on_change`, so a form that needs a submitted value uses the date
  picker or reads the event.

      <.calendar
        id="availability"
        selection="range"
        value={{@from, @to}}
        min={Date.utc_today()}
        disabled_dates={[:weekends]}
        locale="en-GB"
        on_change="availability_changed"
      />

  ## Selection

  `selection` is `"single"` (the default), `"multiple"`, or `"range"`. `value`
  follows that shape:

    * single: a `Date`, an ISO 8601 string, or `nil`
    * multiple: a list of dates
    * range: a `{start, end}` tuple

  Only the date part of a `DateTime` or `NaiveDateTime` is used. Dates are
  wall-clock values; the component never shifts time zones. Values are compared
  and reported as ISO 8601 dates (`YYYY-MM-DD`).

  ## Bounds and disabled dates

  `min` and `max` are inclusive. `disabled_dates` accepts a union of patterns:
  a `Date`, `Date.Range`, ISO 8601 date, `:weekends`, `:weekdays`,
  `{:weekday, 1..7}` (1 is Monday), or `{:month_day, month, day}`. A day is
  disabled when it matches any pattern or is outside `min`/`max`.

  The grid skips disabled days during keyboard navigation. Previous/next
  controls are disabled when the adjacent page is entirely out of range.

  ## Views

  `default_view` is `"day"`, `"month"`, or `"year"`. The heading steps through
  day, month, and year views; picking a month or year drills back into the day
  grid. Views are navigation only in this release; the value is always a date.

  ## Locale and week start

  `locale` localizes month and weekday labels in the browser and sets the
  `lang` attribute. `week_start` is `1` (Monday) through `7` (Sunday), matching
  `Date.day_of_week/1`; when omitted, the browser locale's first day is used,
  falling back to Monday.

  `weekday_format` controls the width of the weekday header labels:
  `"two_letter"` (`Su`, the default), `"short"` (`Sun`), `"narrow"` (`S`), or
  `"long"` (`Sunday`). Narrow and two-letter labels follow the locale's own
  abbreviations.

  `today` overrides the highlighted day, which is useful for deterministic
  rendering and tests. When omitted, the browser's local date is highlighted.
  The current day gets a short underline, including in the month and year
  views.

  `bordered` adds a border and padding around the calendar, for a standalone
  surface. The date picker's popup already supplies its own elevation border.

  ## Multiple months and week numbers

  `number_of_months` shows up to four consecutive months side by side in the
  day view; the header pages the whole window one month at a time. Month and
  year views stay single-column. `week_numbers` adds an ISO-8601 week column
  to the day grid.

  Multi-month calendars are widest in a popup; use one to three months on a
  typical screen and keep `number_of_months` at `1` for the month/year views.

  ## Custom day content

  The `:day` slot replaces the number of a specific date with server-rendered
  content. Pass one entry per date and include the date itself:

      <.calendar value={~D[2026-12-06]}>
        <:day :for={date <- @busy_dates} date={date}>
          <span class="date-dot"></span>
          {date.day}
        </:day>
      </.calendar>

  The client copies the content into every matching grid cell, so navigating
  to another month keeps the content available without a server round-trip.
  Dates without a slot entry keep the default number.

  ## Markup and client behavior

  The grid is rendered by the `FlintUI.Calendar` hook from the `data-*`
  configuration on the root. The server renders the calendar shell, so the
  component needs `flint.js` to display the grid. This lets the client own all
  calendar arithmetic and navigation without a server round-trip per month.

  The grid exposes `data-date` on every day cell, so application CSS can mark
  special dates without a custom slot:

      [data-element="calendar"] [data-date="2026-12-25"] {
        outline: 1px solid var(--fl-color-danger);
      }

  ## Accessibility

  The popup-free calendar is a `role="grid"` with a row per week and one
  focusable day at a time. Day cells carry `aria-selected`; day buttons carry
  the full date as `aria-label`, `aria-current="date"` for today, and
  `aria-disabled` for disabled days. The month/year heading is a button that
  switches views and is announced through a polite live region.

  ## Keyboard

  - `ArrowLeft` / `ArrowRight` - previous or next day.
  - `ArrowUp` / `ArrowDown` - the same weekday, previous or next week.
  - `Home` / `End` - the first or last day of the visible week.
  - `PageUp` / `PageDown` - the previous or next month.
  - `Shift+PageUp` / `Shift+PageDown` - the previous or next year.
  - `Enter` / `Space` - select the focused day.
  - `Escape` - returns focus to the date picker trigger when used in one.
  """

  use FlintUI.Component

  use FlintUI.Behavior,
    hook: "FlintUI.Calendar",
    events: [
      on_change: [
        name: "on_change",
        source: :server,
        doc:
          "The event configured by the `on_change` attribute, pushed with `%{id, selection, values}`
          after the selection changes. Requires a connected LiveView."
      ],
      change: [
        source: :client,
        doc:
          "Dispatched on the root whenever the selection changes. Bubbles up the DOM. The event `detail`
          is a map with `id`, `selection`, and `values`."
      ]
    ],
    server_callbacks: [
      on_change: [payload: [:id, :selection, :values]]
    ]

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "calendar", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "The calendar root. It carries the client configuration."
        },
        %{name: "id", value: "string", doc: "The calendar id, generated when omitted."},
        %{
          name: "phx-hook",
          value: "\"FlintUI.Calendar\"",
          doc: "Attaches the hook that renders the views and grid."
        },
        %{
          name: "[data-selection]",
          value: "\"single\" | \"multiple\" | \"range\"",
          doc: "What the calendar selects."
        },
        %{
          name: "[data-values]",
          value: "JSON array",
          doc: "The selected ISO dates. Single holds zero or one, range zero or two."
        },
        %{
          name: "[data-view]",
          value: "\"day\" | \"month\" | \"year\"",
          doc: "The current drill-down view, managed by the hook."
        },
        %{
          name: "[data-month]",
          value: "YYYY-MM-DD",
          doc: "The initial displayed month, when the value or `month` provides one."
        },
        %{
          name: "[data-locale]",
          value: "string",
          doc: "The BCP-47 locale used for month and weekday labels."
        },
        %{
          name: "lang",
          value: "string",
          doc: "The locale as a `lang` attribute, when `locale` is set."
        },
        %{
          name: "[data-week-start]",
          value: "1..7",
          doc: "The first day of the week, when explicitly set."
        },
        %{
          name: "[data-weekday-format]",
          value: "short | narrow | two_letter | long",
          doc: "How weekday header labels are abbreviated."
        },
        %{
          name: "[data-today]",
          value: "YYYY-MM-DD",
          doc: "The highlighted day, when `today` is set."
        },
        %{
          name: "[data-min]",
          value: "YYYY-MM-DD",
          doc: "The earliest selectable date, when set."
        },
        %{name: "[data-max]", value: "YYYY-MM-DD", doc: "The latest selectable date, when set."},
        %{
          name: "[data-disabled-dates]",
          value: "JSON array",
          doc: "The normalized disabled-date patterns."
        },
        %{
          name: "[data-hide-outside-days]",
          value: "boolean",
          doc: "Present when adjacent-month days are hidden."
        },
        %{
          name: "[data-number-of-months]",
          value: "1..4",
          doc: "The number of consecutive day-view months shown side by side."
        },
        %{
          name: "[data-week-numbers]",
          value: "boolean",
          doc: "Present when the day grid shows ISO-8601 week numbers."
        },
        %{
          name: "[data-bordered]",
          value: "boolean",
          doc: "Present when the calendar draws its own border."
        },
        %{
          name: "[data-on-change]",
          value: "string",
          doc: "The LiveView event pushed when the selection changes."
        }
      ],
      view: [
        %{
          name: "[data-part]",
          value: "view",
          doc: "The container the hook fills with the header and the active view."
        },
        %{
          name: "id",
          value: "string",
          doc: "The view id, derived from the root id."
        },
        %{
          name: "phx-update",
          value: "\"ignore\"",
          doc: "Lets the hook own the view content across LiveView patches."
        }
      ],
      header: [
        %{name: "[data-part]", value: "header", doc: "The navigation row above the grid."}
      ],
      prev: [
        %{name: "[data-part]", value: "prev", doc: "The previous month, year, or decade button."},
        %{name: "aria-label", value: "string", doc: "The control's localized accessible name."}
      ],
      level: [
        %{
          name: "[data-part]",
          value: "level",
          doc: "The heading button that switches between day, month, and year views."
        },
        %{
          name: "aria-live",
          value: "\"polite\"",
          doc: "Announces the visible month or year after navigation."
        }
      ],
      next: [
        %{name: "[data-part]", value: "next", doc: "The next month, year, or decade button."},
        %{name: "aria-label", value: "string", doc: "The control's localized accessible name."}
      ],
      month_panels: [
        %{
          name: "[data-part]",
          value: "month-panels",
          doc: "The row that holds the one to four visible day-view months."
        }
      ],
      month_panel: [
        %{name: "[data-part]", value: "month-panel", doc: "One visible month in the day view."},
        %{
          name: "[data-month]",
          value: "YYYY-MM-DD",
          doc: "The first day of the month shown by this panel."
        }
      ],
      month_title: [
        %{
          name: "[data-part]",
          value: "month-title",
          doc: "The month label above a panel when more than one month is visible."
        }
      ],
      grid: [
        %{
          name: "[data-part]",
          value: "grid",
          doc: "The `role=\"grid\"` day grid, labelled by the heading."
        }
      ],
      weekdays: [
        %{name: "[data-part]", value: "weekdays", doc: "The weekday header row."}
      ],
      weekday: [
        %{
          name: "[data-part]",
          value: "weekday",
          doc: "One weekday column header, rendered with its short and full name."
        }
      ],
      week_number_header: [
        %{
          name: "[data-part]",
          value: "week-number-header",
          doc: "The optional ISO week-number column header."
        }
      ],
      week: [
        %{name: "[data-part]", value: "week", doc: "One `role=\"row\"` week."},
        %{
          name: "[data-range]",
          value: "boolean",
          doc: "Present when the week contains part of the selected or previewed range."
        },
        %{
          name: "[data-range-preview]",
          value: "boolean",
          doc: "Present when the week's range band is a hover or focus preview."
        }
      ],
      week_number: [
        %{
          name: "[data-part]",
          value: "week-number",
          doc: "The optional ISO-8601 week number for a week row."
        },
        %{name: "[data-week-number]", value: "1..53", doc: "The ISO week number."}
      ],
      day: [
        %{
          name: "[data-part]",
          value: "day",
          doc: "One day button inside a `role=\"gridcell\"` cell."
        },
        %{
          name: "[data-date]",
          value: "YYYY-MM-DD",
          doc: "The day's canonical date, also available on the cell."
        },
        %{
          name: "[data-outside]",
          value: "boolean",
          doc: "Present when the day belongs to an adjacent month."
        },
        %{name: "[data-today]", value: "boolean", doc: "Present on today's day."},
        %{name: "[data-selected]", value: "boolean", doc: "Present when the day is selected."},
        %{
          name: "[data-in-range]",
          value: "boolean",
          doc: "Present when the day lies inside a complete or previewed range."
        },
        %{name: "[data-range-start]", value: "boolean", doc: "Present on the range start."},
        %{name: "[data-range-end]", value: "boolean", doc: "Present on the range end."},
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when the day cannot be selected."
        },
        %{
          name: "aria-selected",
          value: "boolean",
          doc: "Set on the grid cell for selected days and days inside a range."
        },
        %{name: "aria-current", value: "\"date\"", doc: "Set on today's button."},
        %{name: "aria-disabled", value: "\"true\"", doc: "Set on disabled days."}
      ],
      day_content: [
        %{
          name: "[data-part]",
          value: "day-content",
          doc: "The wrapper around server-rendered content from the `:day` slot."
        }
      ],
      months: [
        %{
          name: "[data-part]",
          value: "months",
          doc: "The month view grid, shown when the heading steps up from day view."
        }
      ],
      month: [
        %{name: "[data-part]", value: "month", doc: "One month button in the month view."},
        %{
          name: "[data-today]",
          value: "boolean",
          doc: "Present on the month that contains today."
        }
      ],
      years: [
        %{
          name: "[data-part]",
          value: "years",
          doc: "The year view grid, shown when the heading steps up from month view."
        }
      ],
      year: [
        %{name: "[data-part]", value: "year", doc: "One year button in the year view."},
        %{name: "[data-today]", value: "boolean", doc: "Present on the year that contains today."}
      ]
    ],
    states: [
      {"selected", attr: "[data-selected]", part: :day, doc: "A day is selected."},
      {"today",
       selector:
         "[data-element=\"calendar\"] [data-part]:is([data-part=\"day\"], [data-part=\"month\"], [data-part=\"year\"])[data-today]",
       doc: "The current day, month, or year is marked."},
      {"disabled", attr: "[data-disabled]", part: :day, doc: "A day cannot be selected."}
    ]
  ]

  alias FlintUI.{API, Field}
  alias FlintUI.Calendar.Values

  @views ~w(day month year)

  @impl true
  def meta do
    %Meta{
      name: :calendar,
      type: :form,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "ArrowLeft / ArrowRight",
        description: "Moves focus to the previous or next day, crossing month boundaries."
      },
      %Meta.Keyboard{
        keys: "ArrowUp / ArrowDown",
        description: "Moves focus to the same weekday in the previous or next week."
      },
      %Meta.Keyboard{
        keys: "Home / End",
        description: "Moves focus to the first or last day of the visible week."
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
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    selection = Values.selection!(Map.get(assigns, :selection, "single"))
    values = Values.values(Map.get(assigns, :value), selection, :value)
    min = Values.iso(Map.get(assigns, :min), :min)
    max = Values.iso(Map.get(assigns, :max), :max)
    month = displayed_month(assigns, values)
    today = Values.iso(Map.get(assigns, :today), :today)
    week_start = Values.week_start(Map.get(assigns, :week_start))
    weekday_format = Values.weekday_format!(Map.get(assigns, :weekday_format, "two_letter"))
    disabled = Values.disabled_dates(Map.get(assigns, :disabled_dates))
    months = number_of_months(assigns)

    root =
      %{
        "id" => derived_id(assigns),
        "phx-hook" => hook_name(),
        "data-element" => "calendar",
        "data-part" => "root",
        "data-selection" => selection,
        "data-values" => JSON.encode!(values),
        "data-view" => default_view(assigns),
        "data-number-of-months" => to_string(months),
        "data-weekday-format" => weekday_format,
        "data-disabled-dates" => JSON.encode!(disabled)
      }
      |> Field.put_present("data-month", month)
      |> Field.put_present("data-locale", Map.get(assigns, :locale))
      |> Field.put_present("lang", Map.get(assigns, :locale))
      |> Field.put_present("data-week-start", week_start)
      |> Field.put_present("data-today", today)
      |> Field.put_present("data-min", min)
      |> Field.put_present("data-max", max)
      |> Field.put_present("data-on-change", Map.get(assigns, :on_change))
      |> maybe_flag("data-hide-outside-days", Map.get(assigns, :hide_outside_days, false))
      |> maybe_flag("data-week-numbers", Map.get(assigns, :week_numbers, false))
      |> maybe_flag("data-bordered", Map.get(assigns, :bordered, false))

    %{
      root: root,
      view: %{
        "data-part" => "view",
        "id" => "#{root["id"]}-view",
        "phx-update" => "ignore"
      }
    }
  end

  @doc false
  schema_attrs(:render,
    attrs: [
      %{name: :root_attrs, type: :map, default: %{}, doc: false},
      %{name: :id, type: :any, default: nil, doc: "The calendar id, generated when omitted."},
      %{
        name: :selection,
        type: :string,
        default: "single",
        values: ~w(single multiple range),
        doc: "What the calendar selects: `single`, `multiple`, or `range`."
      },
      %{
        name: :value,
        type: :any,
        doc:
          "The selected value. A `Date` or ISO string for `single`, a list for `multiple`, and a `{start, end}` tuple
          for `range`."
      },
      %{name: :min, type: :any, default: nil, doc: "The earliest selectable date."},
      %{name: :max, type: :any, default: nil, doc: "The latest selectable date."},
      %{
        name: :disabled_dates,
        type: :list,
        default: [],
        doc:
          "A union of disabled-date patterns: dates, `Date.Range`s, `:weekends`, `:weekdays`, `{:weekday, 1..7}`, and
          `{:month_day, month, day}`."
      },
      %{
        name: :locale,
        type: :string,
        default: nil,
        doc:
          "A BCP-47 locale for month and weekday labels. The browser falls back to the document language when omitted."
      },
      %{
        name: :week_start,
        type: :integer,
        default: nil,
        doc:
          "The first day of the week, from `1` (Monday) to `7` (Sunday). Defaults to the locale's first day, then
          Monday."
      },
      %{
        name: :weekday_format,
        type: :string,
        default: "two_letter",
        values: ~w(short narrow two_letter long),
        doc:
          "How weekday header labels are abbreviated: `two_letter` (`Su`), `short` (`Sun`), `narrow` (`S`), or `long`
          (`Sunday`)."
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
          "The initial displayed month. Defaults to the month of the first selected value, then the browser's current
          month."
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
        name: :bordered,
        type: :boolean,
        default: false,
        doc: "Whether the calendar draws its own border, for use as a standalone surface."
      },
      %{
        name: :number_of_months,
        type: :integer,
        default: 1,
        doc: "The number of consecutive day-view months shown side by side, from `1` to `4`."
      },
      %{
        name: :week_numbers,
        type: :boolean,
        default: false,
        doc: "Whether the day grid shows ISO-8601 week numbers."
      },
      %{
        name: :on_change,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when the selection changes. The payload is a map with `id`, `selection`, and
          `values`."
      },
      %{name: :class, type: :any, default: nil, doc: "Additional classes for the calendar root."},
      %{
        name: :rest,
        type: :global,
        doc: "Additional HTML and LiveView attributes, rendered on the root."
      }
    ],
    slots: [
      %{
        name: :day,
        doc: "Server-rendered content for a specific date. Each entry needs a `date`.",
        attrs: [
          %{name: :date, type: :any, required: true, doc: "The date whose day cell is replaced."}
        ]
      }
    ]
  )

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :root_attrs, Map.get(assigns, :root_attrs, %{}))

    ~H"""
    <div
      {@rest}
      {@flint_parts[:root]}
      {@root_attrs}
      class={@class}
    >
      <div {@flint_parts[:view]}></div>
      <template
        :for={day <- @day}
        data-day-content
        data-date={Values.iso(day.date, :day)}
      >
        {render_slot(day)}
      </template>
    </div>
    """
  end

  defp derived_id(assigns) do
    case Map.get(assigns, :id) do
      id when is_binary(id) and id != "" -> id
      _ -> API.use_id("fl-calendar")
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

  defp displayed_month(assigns, values) do
    month =
      Values.month(Map.get(assigns, :month), :month) ||
        case values do
          [first | _] -> Values.month(first, :value)
          [] -> nil
        end

    month && Date.to_iso8601(month)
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

  defp maybe_flag(attrs, _key, value) when value in [false, nil], do: attrs
  defp maybe_flag(attrs, key, _value), do: Map.put(attrs, key, true)
end
