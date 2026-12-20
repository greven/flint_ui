defmodule FlintUI.Base.Select do
  @moduledoc """
  Renders a searchable, custom single or multiple select.

  Use this component when a native `<select>` is not enough: you need custom
  option content, client-side filtering, tags for multiple values, or a popup
  that matches the rest of the design system. For simple forms and progressive
  enhancement, keep `FlintUI.input type="select"`.

      <.select
        field={@form[:country]}
        label="Country"
        sublabel="Required"
        description="Where we calculate sales tax."
        help="You can change this later."
        placeholder="Select a country"
        options={@countries}
        searchable
        clearable
      />

  ## Label, sublabel, hint, description, and help

  `label` names the combobox and `sublabel` adds a short muted qualifier beside
  it. `hint` adds a short muted note at the end of the same label row. `hint`,
  `sublabel`, and the label sit inside the label element and are announced with
  the combobox's name. `description` renders explanatory text between the label
  and the control; `help` renders supporting text below the control. The
  description and help sit outside the label and are linked with
  `aria-describedby`.

  ## Prefix and suffix slots

  Four slots frame the control, matching `FlintUI.input`. `:inner_prefix` and
  `:inner_suffix` render inside the control border, and `:outer_prefix` and
  `:outer_suffix` render outside it, on either side of the control box.

      <.select name="category" label="Category" options={@categories}>
        <:inner_prefix>
          <.icon name="lucide-folder" class="fl-size-sm" />
        </:inner_prefix>
      </.select>

      <.select name="filtered" label="Filtered" options={@options}>
        <:outer_prefix>Filter:</:outer_prefix>
        <:outer_suffix>
          <.button size="md">Apply</.button>
        </:outer_suffix>
      </.select>

  Each slot also takes a `class` attribute that lands on the wrapper the slot
  renders. An `:inner_suffix` replaces the default chevron indicator. The
  styled theme renders outer slots as addons that share the control's fill and
  height; a styled button placed directly in an outer slot becomes the segment
  itself, so give it the same `size` as the select. Inner slots sit inside the
  clickable trigger, so keep their content decorative or textual and put
  interactive content in an outer slot.

  ## Custom toggle label

  `:toggle_label` replaces only the content displayed for the selected value.
  The default control chrome, clear button, indicator, and affixes stay in
  place. The block runs once per option plus a placeholder item and receives the
  option map with `label`, `value`, `selected`, `description`, `keywords`, and
  `option_disabled`, plus the field-level values. Only the selected item is
  displayed; the hook moves `data-selected` on selection without a server
  round-trip. For multiple selects without `display="tags"`, every selected
  value renders its own item.

      <.select field={@form[:user]} label="User" options={@users}>
        <:toggle_label :let={toggle}>
          <span class="fl-inline-flex fl-items-center fl-gap-sm">
            <.avatar name={toggle.label} size="xs" />
            {toggle.label || toggle.placeholder}
          </span>
        </:toggle_label>
      </.select>

  Inline search needs the visible combobox input, so `:toggle_label` requires
  `search_mode="popup"` when `searchable` is set. Use the `:tag` slot for chips
  when `display="tags"`. The slot is ignored when `:toggle` replaces the whole
  control.

  ## Options

  `options` is a list of maps or keyword lists. `value` is required. `label`
  defaults to the value, `description` renders a second line and joins filtering,
  `keywords` joins filtering without being rendered, `disabled` skips the
  option, and `group` renders a heading and a `role="group"` wrapper around
  consecutive options with the same group:

      options={[
        %{value: "pt", label: "Portugal", group: "Europe", keywords: ["lisbon"]},
        %{value: "us", label: "United States", group: "Americas", description: "Americas"},
        %{value: "aq", label: "Antarctica", group: "Other", description: "South Pole", disabled: true}
      ]}

  Group headings follow first appearance. Options without a `group` stay
  ungrouped, and the client-side filter hides a group when none of its options
  match.

  Values are compared and submitted as strings, matching native form behavior.
  A selected value that is no longer present in `options` still renders as the
  raw value, so a server may paginate or replace the option list without losing
  the selection.

  The `:option` slot replaces the label and description content of each option.
  The base still renders the option wrapper, its roles, selection state, pointer
  behavior, and the selected check indicator:

      <.select field={@form[:member]} label="Member" options={@members}>
        <:option :let={option}>
          <span class="fl-inline-flex fl-items-center fl-gap-sm">
            <.avatar name={option.label} size="xs" />
            {option.label}
          </span>
        </:option>
      </.select>

  Keep slot content non-interactive: options are not focusable, and a nested
  button or link would break the combobox focus model. The `:empty` slot replaces
  the empty message.

  The `:header` and `:footer` slots render inside the popup, outside the
  scrollable listbox, with a divider between each region and the options. Use
  them for context, bulk actions, or a result count.

  With `display="tags"`, the `:tag` slot replaces the inner content of each tag.
  The base keeps the tag wrapper and its remove button, so the slot only supplies
  the visual body:

      <.select field={@form[:members]} options={@members} multiple display="tags">
        <:tag :let={option}>
          <span class="fl-inline-flex fl-items-center fl-gap-xs">
            <.avatar name={option.label} size="xs" />
            {option.label}
          </span>
        </:tag>
      </.select>

  The hook clones this content for values selected after mount, so keep it
  presentational: avoid interactive elements, LiveView bindings, and duplicate
  DOM ids.

  The `:toggle` slot replaces the visible control. Use it when the default field
  chrome is not the right design. The base keeps the combobox input (visually
  hidden), focus, ARIA, keyboard, the popup, and the hidden form inputs; the slot
  owns the border, padding, hover, focus, indicator, and any clear affordance:

      <.select id="assignee" name="assignee" options={@users} value="grace">
        <:toggle :let={toggle}>
          <div class="fl-flex fl-items-center fl-gap-sm fl-border fl-rounded-md">
            <.icon name="lucide-user" class="fl-size-sm" />
            <span class="fl-flex-1 fl-truncate">{toggle.label || toggle.placeholder}</span>
            <.icon name="lucide-chevrons-up-down" class="fl-size-sm" />
          </div>
        </:toggle>
      </.select>

  The slot is invoked once per option, plus a placeholder item. Only the
  selected item is displayed; the hook moves `data-selected` as the selection
  changes, so the custom toggle stays in sync without a server round-trip. Each
  item receives the option's `label`, `value`, `description`, `keywords`,
  `selected`, and `option_disabled`, plus the field-level `values`,
  `selected_options`, `placeholder`, `multiple`, `disabled`, `clear`, and
  `indicator`. Use `toggle.label || toggle.placeholder` to cover the empty
  state. The last two attributes are the default clear and indicator hooks, so a
  custom toggle can opt into the same behavior:

      <button {toggle.clear} aria-label="Clear">...</button>
      <span {toggle.indicator}>...</span>

  Keep the slot presentational: the hidden input remains the combobox focus
  target, so avoid nested controls except for the clear button. A custom toggle
  replaces the default clear button and indicator; render them from the slot
  when you need them. Inline search needs the visible combobox input, so
  `:toggle` requires `search_mode="popup"` when `searchable` is set. Use
  `:toggle_label` to customize only the selected-value content and keep the
  default control chrome.

  ## Native-style positioning

  Set `align_item_with_trigger` on a single, non-searchable select to open the
  list with the selected option over the control, like a native macOS menu. The
  selected option's text lines up with the trigger label, and the popup overlays
  the control and extends above and below it when there is room, so the selected
  row reads as part of the input. Opening with `ArrowDown` or
  `ArrowUp` targets the first or last option instead, and multiple selects,
  searchable selects, typeahead, and touch or pen input use normal positioning.
  The aligned list falls back to `placement`, `align`, and `offset` when it does
  not fit in the viewport:

      <.select
        field={@form[:country]}
        label="Country"
        options={@countries}
        align_item_with_trigger
      />

  ## Search and typeahead

  `searchable` filters options against their label, value, description, and
  keywords as the user types. Matching ignores case and diacritics, so `"sao"`
  finds `"São"`. Filtering is client-side by default and does not round-trip.

  Set `on_search` to let a LiveView own filtering instead. The hook debounces
  input by `search_debounce` milliseconds and pushes `%{id, query, values}`; the
  server reassigns `options`. Client-side matching is disabled, so the rendered
  option list is the source of truth. The query is preserved when the popup
  closes, keeping the server results and search field in sync.

      <.select
        field={@form[:country]}
        label="Country"
        options={@countries}
        searchable
        on_search="search_countries"
        loading={@loading}
      />

  Set `loading` while the server is fetching. The options are hidden, the
  listbox is marked busy, and the `:loading_indicator` slot renders a status row.
  A query shorter than `search_threshold` sends `""` so the server can restore
  the unfiltered list.

  `search_mode` controls where that field lives. `inline` (the default) edits
  the trigger input, the standard autocomplete/combobox pattern. `popup` keeps
  the selected state in the trigger and moves the search field to the top of the
  popup; it is useful for tag-heavy multiple selects because the tags never
  compete with the search input for room. The popup field is a borderless row
  with a leading search icon, named by `search_label`, so the highlighted option
  carries the visual focus while arrows navigate the list.

  `search_threshold` requires a minimum query length before filtering starts.
  Below the threshold the full list stays visible. It defaults to `0`, which
  filters as soon as the user types.

  Without `searchable`, the combobox input stays read-only and typing runs native
  select-style typeahead over the option labels.

  ## Paginated options

  Set `on_load_more` when the server owns the option list page by page. The
  component appends a load-more row as a real `role="option"`, and pushes
  `%{id, query, values}` when the listbox approaches its end or the row is
  chosen. It also marks the listbox busy and disables the row while
  `loading_more` is set:

      <.select
        field={@form[:country]}
        label="Country"
        options={@countries}
        searchable
        on_search="search_countries"
        on_load_more="load_more_countries"
        has_more={@has_more}
        loading_more={@loading_more}
      />

  The server sets `loading_more` while fetching, appends the next page to
  `options`, then clears `loading_more` and updates `has_more`. The event
  carries the current query, so pagination and `on_search` can share one
  cursor and one option list. Use `on_search` rather than client-side filtering
  when the option set is paginated: the client can only filter the pages it has
  received.

  ## Multiple values

  `multiple` keeps the popup open while the user toggles options. Selected
  values render as a comma-separated list by default. Set `display="tags"` to
  render each value as a removable tag instead. Set `tag_overflow="collapse"` to
  keep the tags on one row and replace the values that do not fit with a `+n`
  tag. `max` caps the number of values: once reached, unselected options become
  unavailable until a value is removed. Each selected value submits as a
  repeated hidden input named with a `[]` suffix. When nothing is selected, no
  hidden input is rendered, matching a native `<select multiple>`: use
  `params["tags"] || []` on the server.

  ## Creatable values

  Set `creatable` on a searchable select to let users submit a value that is not
  in `options`. The hook appends a create row to the listbox while the trimmed
  query is non-empty and does not exactly match an option label or value. The
  row is a real `role="option"`, so arrows reach it and `Enter` creates it
  without leaving the combobox or opening a second dialog:

      <.select
        field={@form[:tags]}
        label="Tags"
        options={@tags}
        multiple
        display="tags"
        searchable
        creatable
      />

  With `options={[]}` this becomes a free-text tag input: every committed query
  is a new value. The created value is the trimmed query. The hook adds it to
  the list optimistically as a normal option, so it stays visible and
  selectable without a server round-trip; it renders with the raw value until
  `options` includes it, and the server can persist it later. `create_message`
  controls the row text and supports `%{query}`. A query that exactly matches
  an existing option never creates a duplicate. Creation is unavailable while
  `loading` is set and once `max` is reached. A custom `:tag` slot falls back to
  the raw value for a newly created tag until `options` contains it, because
  there is no option to render.

  Set `on_create` to tell the server about the new value. The event receives
  `%{id, value, values}` after the optimistic selection, so add the value to
  `options` and to the field's value in the handler. If the server normalizes
  the value, the patched `data-values` reconciles the control. `creatable`
  requires `searchable`. It cannot be combined with the `:toggle` or
  `:toggle_label` slots yet: custom toggle items are rendered per option, so a
  value the server has not rendered has nothing to display.

  The create row is inline because a modal or a header button would move focus
  out of the combobox and break the one-focus-owner pattern. Use the `:header`,
  `:footer`, or `:empty` slots when you need a separate "manage options" action.

  ## Forms and LiveView

  Pass a `Phoenix.HTML.FormField` to derive `id`, `name`, `value`, and errors:

      <.select field={@form[:tags]} label="Tags" options={@tags} multiple />

  The component renders hidden inputs for the form. The JavaScript hook keeps
  them in sync and dispatches an `input`/`change` event through the combobox
  input, so a form-level `phx-change` sees the new value. Put `phx-change` on the
  enclosing `<form>`, not on `<.select>`. For a standalone select, set
  `on_change` to push the value to the server.

  Set `on_highlight` to observe pointer and keyboard movement through the
  active option without changing the selection. Set `on_close` when you also
  need to discard transient state after the list closes. Both also dispatch
  bubbling `fl:select:highlight` and `fl:select:close` DOM events for
  client-side interactions that need no server round-trip.

  ## Accessibility

  The combobox input keeps focus in inline mode; options are never focusable.
  The active option is announced through `aria-activedescendant`, and the
  listbox is `aria-multiselectable` when `multiple` is set. In popup mode focus
  moves to a searchbox in the popup and returns to the trigger on close. The
  label points at the combobox with `for`; description, help, and errors are
  linked with `aria-describedby`. Disabled options are skipped by the keyboard
  and marked `aria-disabled`.

  ## Keyboard

  - `ArrowDown` / `ArrowUp` - opens the list and moves through visible options.
  - `Home` / `End` - moves to the first or last visible option.
  - `Enter` - selects the active option, or creates the typed value when the
    creatable row is active. A single select closes; a multiple select stays
    open.
  - `Space` - selects the active option on a non-searchable select. On a
    searchable select it types a space.
  - `Escape` - closes the list, restores the search input, and keeps focus.
  - `Tab` / `Shift+Tab` - closes the list and moves focus out.
  - `Backspace` - removes the last tag in `display="tags"` mode when the search
    input is empty.
  - Printable characters - run label typeahead on a non-searchable select.
  """

  use FlintUI.Component

  alias FlintUI.Field

  @impl true
  def meta do
    %Meta{
      name: :select,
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
          name: "id",
          value: "string",
          description:
            "Unique component DOM id. Derived from `field` or `name` when possible, otherwise generated."
        },
        %Meta.PartAttr{
          name: "phx-hook",
          value: "FlintUI.Select",
          description: "The JS hook that filters, navigates, selects, and syncs the form values."
        },
        %Meta.PartAttr{
          name: "[data-element]",
          value: "select",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the root element."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("open" | "closed"),
          description: "Current popup state, managed by the hook."
        },
        %Meta.PartAttr{
          name: "[data-values]",
          value: "JSON array",
          description: "The server-owned selected values, used by the hook to reconcile state."
        },
        %Meta.PartAttr{
          name: "[data-filled]",
          value: "boolean",
          description: "Present when at least one value is selected."
        },
        %Meta.PartAttr{
          name: "[data-multiple]",
          value: "boolean",
          description: "Present when the select accepts multiple values."
        },
        %Meta.PartAttr{
          name: "[data-searchable]",
          value: "boolean",
          description: "Present when the select filters options as the user types."
        },
        %Meta.PartAttr{
          name: "[data-search-mode]",
          value: ~s("inline" | "popup"),
          description:
            "Where the search field lives: the trigger combobox or a field at the top of the popup."
        },
        %Meta.PartAttr{
          name: "[data-search-threshold]",
          value: "number",
          description: "Minimum query length before filtering starts."
        },
        %Meta.PartAttr{
          name: "[data-on-search]",
          value: "string",
          description:
            "The LiveView event pushed with `%{id, query, values}` when server-side search is enabled."
        },
        %Meta.PartAttr{
          name: "[data-creatable]",
          value: "boolean",
          description: "Present when the searchable select can create values outside `options`."
        },
        %Meta.PartAttr{
          name: "[data-on-create]",
          value: "string",
          description:
            "The LiveView event pushed with `%{id, value, values}` after a creatable value is committed."
        },
        %Meta.PartAttr{
          name: "[data-create-message]",
          value: "string",
          description: "The create row text template, including `%{query}`."
        },
        %Meta.PartAttr{
          name: "[data-search-debounce]",
          value: "number",
          description: "Debounce in milliseconds before the server search event is pushed."
        },
        %Meta.PartAttr{
          name: "[data-loading]",
          value: "boolean",
          description: "Present while the option list is loading."
        },
        %Meta.PartAttr{
          name: "[data-empty-message]",
          value: "string",
          description: "The empty message pattern, including an optional `%{query}` placeholder."
        },
        %Meta.PartAttr{
          name: "[data-display]",
          value: ~s("text" | "tags"),
          description:
            "How selected values render for `multiple`: a comma-separated list or removable tags."
        },
        %Meta.PartAttr{
          name: "[data-tag-overflow]",
          value: ~s("wrap" | "collapse"),
          description:
            "Whether overflowing tags wrap to another row or collapse behind a `+n` tag."
        },
        %Meta.PartAttr{
          name: "[data-max]",
          value: "number",
          description: "Maximum number of values a multiple select accepts, when set."
        },
        %Meta.PartAttr{
          name: "[data-maxed]",
          value: "boolean",
          description: "Present when a multiple select has reached its `max`."
        },
        %Meta.PartAttr{
          name: "[data-clearable]",
          value: "boolean",
          description: "Present when a clear button is rendered."
        },
        %Meta.PartAttr{
          name: "[data-disabled]",
          value: "boolean",
          description: "Present when the select is disabled."
        },
        %Meta.PartAttr{
          name: "[data-invalid]",
          value: "boolean",
          description: "Present when the field has at least one error."
        },
        %Meta.PartAttr{
          name: "[data-required]",
          value: "boolean",
          description: "Present when the field is required."
        },
        %Meta.PartAttr{
          name: "[data-align-item-with-trigger]",
          value: "boolean",
          description: "Present when the list can open with the selected option over the control."
        },
        %Meta.PartAttr{
          name: "[data-toggle-label]",
          value: "boolean",
          description:
            "Present when the `:toggle_label` slot supplies the selected-value content."
        },
        %Meta.PartAttr{
          name: "[data-placement]",
          value: ~s("top" | "bottom" | "left" | "right"),
          description: "Preferred side of the control, from the `placement` attribute."
        },
        %Meta.PartAttr{
          name: "[data-align]",
          value: ~s("start" | "center" | "end"),
          description: "Preferred alignment along the side, from the `align` attribute."
        },
        %Meta.PartAttr{
          name: "[data-offset]",
          value: "number",
          description: "Gap between the control and the listbox, in pixels."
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
          description: "The field label element, associated with the combobox."
        },
        %Meta.PartAttr{
          name: "for",
          value: "string",
          description: "The combobox id."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The label id, used by the listbox's accessible name."
        }
      ],
      label_text: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "label_text",
          description: "The label text and sublabel row."
        }
      ],
      sublabel: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "sublabel",
          description: "A short muted qualifier shown after the label text, such as `Optional`."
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
          description: "The description id, derived from the component id."
        }
      ],
      row: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "row",
          description:
            "The control row. It places the outer affix slots on either side of the control box."
        }
      ],
      outer_prefix: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "outer_prefix",
          description:
            "Content outside the control border, before the control. It may contain an interactive control."
        }
      ],
      control: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "control",
          description:
            "The bordered control surface. It carries the field primitive's box, state, and focus hooks."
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
            "Content inside the control border, before the trigger. Keep it decorative or textual."
        }
      ],
      trigger: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "trigger",
          description:
            "The clickable row inside the control. It holds the tags and the search input."
        }
      ],
      toggle_label: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "toggle_label",
          description:
            "The wrapper for the custom selected-value content rendered by the `:toggle_label` slot."
        }
      ],
      toggle_label_item: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "toggle_label_item",
          description:
            "One item rendered by the `:toggle` or `:toggle_label` slot. Only the selected item is visible; the placeholder item has no `data-value`."
        },
        %Meta.PartAttr{
          name: "[data-value]",
          value: "string",
          description: "The option value represented by this custom toggle item."
        },
        %Meta.PartAttr{
          name: "[data-selected]",
          value: "boolean",
          description:
            "Present on the selected item, or on the placeholder item when nothing is selected."
        }
      ],
      chips: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "chips",
          description:
            "The wrapper for selected-value tags when `display=\"tags\"`. It is empty in text display mode."
        }
      ],
      chip: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "chip",
          description: "One selected value in a multiple select."
        },
        %Meta.PartAttr{
          name: "[data-value]",
          value: "string",
          description: "The selected value represented by the chip."
        }
      ],
      chip_label: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "chip_label",
          description: "The truncated label inside a chip."
        }
      ],
      chip_overflow: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "chip_overflow",
          description:
            "The `+n` tag when `tag_overflow` is `collapse`; it names the hidden selected values."
        },
        %Meta.PartAttr{
          name: "role",
          value: "status",
          description: "Announces the hidden selected-value count when it changes."
        }
      ],
      chip_overflow_count: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "chip_overflow_count",
          description: "The hidden selected-value count inside the overflow tag."
        }
      ],
      chip_remove: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "chip_remove",
          description: "The native button that removes its chip."
        },
        %Meta.PartAttr{
          name: "type",
          value: "button",
          description: "Prevents the chip button from submitting an enclosing form."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "Names the removal action and the value."
        },
        %Meta.PartAttr{
          name: "[data-value]",
          value: "string",
          description: "The value removed by this button."
        }
      ],
      search: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "search",
          description:
            "The native input that owns the combobox role and focus. It is read-only when not searchable."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The combobox id, derived from the component id."
        },
        %Meta.PartAttr{
          name: "role",
          value: "combobox",
          description: "Exposes the ARIA combobox pattern."
        },
        %Meta.PartAttr{
          name: "aria-expanded",
          value: ~s("true" | "false"),
          description: "Whether the listbox is open."
        },
        %Meta.PartAttr{
          name: "aria-controls",
          value: "string",
          description: "The listbox id."
        },
        %Meta.PartAttr{
          name: "aria-activedescendant",
          value: "string",
          description: "The active option id while the listbox is open."
        },
        %Meta.PartAttr{
          name: "aria-autocomplete",
          value: "list",
          description: "Present when searchable in inline mode."
        },
        %Meta.PartAttr{
          name: "readonly",
          value: "boolean",
          description:
            "Present when the select is not searchable, or when `search_mode=\"popup\"` keeps the display in the trigger."
        }
      ],
      clear: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "clear",
          description: "The optional native button that clears the selection."
        },
        %Meta.PartAttr{
          name: "type",
          value: "button",
          description: "Prevents the button from submitting an enclosing form."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible clear label, from `clear_label`."
        },
        %Meta.PartAttr{
          name: "hidden",
          value: "boolean",
          description: "Present while no value is selected."
        }
      ],
      indicator: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "indicator",
          description: "The decorative chevron. It rotates in the open state."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The chevron is decorative; the input carries the state."
        }
      ],
      inner_suffix: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "inner_suffix",
          description:
            "Content inside the control border, after the trigger. It replaces the default indicator; keep it decorative or textual."
        }
      ],
      outer_suffix: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "outer_suffix",
          description:
            "Content outside the control border, after the control. It may contain an interactive control."
        }
      ],
      content: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "content",
          description:
            "The manual popover that holds the listbox. It is rendered in the browser top layer."
        },
        %Meta.PartAttr{
          name: "popover",
          value: "manual",
          description: "Keeps the popup in the top layer without native light-dismiss behavior."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("open" | "closed"),
          description: "The popup state, managed by the hook."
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
        },
        %Meta.PartAttr{
          name: "[data-item-aligned]",
          value: "boolean",
          description:
            "Present while the open list is positioned with the selected option over the control."
        },
        %Meta.PartAttr{
          name: "[data-empty]",
          value: "boolean",
          description:
            "Present while no option is visible. The theme hides the listbox and shows the empty state."
        }
      ],
      search_header: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "search_header",
          description:
            "The wrapper for the popup search field when `searchable` and `search_mode=\"popup\"`."
        }
      ],
      popup_search_icon: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "popup_search_icon",
          description: "The decorative search icon before the popup search field."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The icon is decorative; the searchbox carries the field's name."
        }
      ],
      popup_search: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "popup_search",
          description:
            "The search field at the top of the popup. It filters the listbox while the trigger keeps the selected state."
        },
        %Meta.PartAttr{
          name: "role",
          value: "searchbox",
          description: "Exposes the popup filter as a search field."
        },
        %Meta.PartAttr{
          name: "aria-controls",
          value: "string",
          description: "The listbox id."
        }
      ],
      header: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "header",
          description: "Optional content above the listbox when the `:header` slot is given."
        }
      ],
      separator: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "separator",
          description: "Divides the header or footer region from the listbox."
        },
        %Meta.PartAttr{
          name: "role",
          value: "separator",
          description: "Exposes the divider as a structural separator."
        }
      ],
      listbox: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "listbox",
          description: "The scroll container with the listbox role."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The listbox id, referenced by the combobox's `aria-controls`."
        },
        %Meta.PartAttr{
          name: "role",
          value: "listbox",
          description: "Exposes the option collection."
        },
        %Meta.PartAttr{
          name: "aria-multiselectable",
          value: "true",
          description: "Present when `multiple` is set."
        },
        %Meta.PartAttr{
          name: "aria-busy",
          value: "true",
          description: "Present while `loading` is set."
        },
        %Meta.PartAttr{
          name: "aria-labelledby",
          value: "string",
          description: "The label id, when a label is rendered."
        }
      ],
      group: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "group",
          description: "Wraps consecutive options that share a `group` label."
        },
        %Meta.PartAttr{
          name: "role",
          value: "group",
          description: "Exposes the option group to assistive technology."
        },
        %Meta.PartAttr{
          name: "aria-labelledby",
          value: "string",
          description: "The associated group label id."
        }
      ],
      group_label: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "group_label",
          description: "The visible heading for an option group."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The group label id, referenced by the group's `aria-labelledby`."
        }
      ],
      option: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "option",
          description: "One selectable option row."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The option id, referenced by `aria-activedescendant`."
        },
        %Meta.PartAttr{
          name: "role",
          value: "option",
          description: "Exposes the option."
        },
        %Meta.PartAttr{
          name: "aria-selected",
          value: ~s("true" | "false"),
          description: "Whether the option is selected."
        },
        %Meta.PartAttr{
          name: "aria-disabled",
          value: "true",
          description: "Present when the option cannot be selected."
        },
        %Meta.PartAttr{
          name: "[data-value]",
          value: "string",
          description: "The submitted value."
        },
        %Meta.PartAttr{
          name: "[data-label]",
          value: "string",
          description: "The option label, used by filtering and the selected display."
        },
        %Meta.PartAttr{
          name: "[data-description]",
          value: "string",
          description: "The option description, also included in filtering."
        },
        %Meta.PartAttr{
          name: "[data-keywords]",
          value: "string",
          description: "Space-separated filtering aliases."
        },
        %Meta.PartAttr{
          name: "[data-group]",
          value: "string",
          description: "The option's group label, when grouped."
        },
        %Meta.PartAttr{
          name: "[data-index]",
          value: "number",
          description: "The option's render index, used to derive its id."
        },
        %Meta.PartAttr{
          name: "[data-active]",
          value: "boolean",
          description: "Managed by the hook; marks the highlighted option."
        }
      ],
      option_label: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "option_label",
          description: "The option's primary label."
        }
      ],
      option_description: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "option_description",
          description: "The optional secondary description."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The description id, linked from the option."
        }
      ],
      option_indicator: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "option_indicator",
          description: "The decorative check mark shown on selected options."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The check is decorative; `aria-selected` carries the state."
        }
      ],
      create_option: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "create_option",
          description:
            "The inline create row when `creatable` is set. It is a real option, hidden until the query has no exact match."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The create row id, referenced by `aria-activedescendant` while active."
        },
        %Meta.PartAttr{
          name: "role",
          value: "option",
          description: "Exposes the create action as a selectable option."
        },
        %Meta.PartAttr{
          name: "aria-selected",
          value: "false",
          description: "The create row is an action, never a selected value."
        },
        %Meta.PartAttr{
          name: "[data-value]",
          value: "string",
          description: "The trimmed query the row will create. Managed by the hook."
        },
        %Meta.PartAttr{
          name: "hidden",
          value: "boolean",
          description:
            "Present while the query is empty, matches an option, or cannot be created."
        }
      ],
      create_icon: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "create_icon",
          description: "The decorative plus icon before the create message."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The icon is decorative; the create message carries the action."
        }
      ],
      create_label: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "create_label",
          description: "The create message, including the current query."
        }
      ],
      load_more: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "load_more",
          description:
            "The load-more row when `on_load_more` is set. It is a real option, shown while `has_more` or `loading_more` is true."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The load-more row id, referenced by `aria-activedescendant` while active."
        },
        %Meta.PartAttr{
          name: "role",
          value: "option",
          description: "Exposes the load-more action as a selectable option."
        },
        %Meta.PartAttr{
          name: "aria-selected",
          value: "false",
          description: "The load-more row is an action, never a selected value."
        },
        %Meta.PartAttr{
          name: "aria-disabled",
          value: "true",
          description: "Present while `loading_more` blocks another request."
        },
        %Meta.PartAttr{
          name: "[data-loading-more]",
          value: "boolean",
          description: "Present while the next page is loading."
        },
        %Meta.PartAttr{
          name: "hidden",
          value: "boolean",
          description: "Present unless `has_more` or `loading_more` is set."
        }
      ],
      load_more_icon: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "load_more_icon",
          description: "The decorative chevron or spinner before the load-more message."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The icon is decorative; the row text carries the action."
        }
      ],
      load_more_label: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "load_more_label",
          description:
            "The load-more message, switching to the loading message while a page loads."
        }
      ],
      loading: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "loading",
          description: "The loading row shown while `loading` is set."
        },
        %Meta.PartAttr{
          name: "role",
          value: "status",
          description: "Announces when the option list starts loading."
        },
        %Meta.PartAttr{
          name: "aria-live",
          value: "polite",
          description: "Announces loading changes without interrupting typing."
        },
        %Meta.PartAttr{
          name: "hidden",
          value: "boolean",
          description: "Present unless `loading` is set."
        }
      ],
      empty: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "empty",
          description: "The empty state shown when no option is visible."
        },
        %Meta.PartAttr{
          name: "role",
          value: "status",
          description: "Announces when the result set becomes empty."
        },
        %Meta.PartAttr{
          name: "aria-live",
          value: "polite",
          description: "Announces empty result changes without interrupting typing."
        },
        %Meta.PartAttr{
          name: "hidden",
          value: "boolean",
          description: "Managed by the hook when filtering hides every option."
        }
      ],
      footer: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "footer",
          description: "Optional content below the listbox when the `:footer` slot is given."
        }
      ],
      help: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "help",
          description: "Supporting text linked with `aria-describedby`."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The help id, derived from the component id."
        }
      ],
      error: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "error",
          description: "One error message, linked with `aria-describedby`."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The error id, derived from the component id and message index."
        }
      ],
      error_icon: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "error_icon",
          description: "The decorative warning icon before an error message."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The icon is decorative; the message text carries the error."
        }
      ]
    ]
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "ArrowDown / ArrowUp",
        description: "Opens the list and moves the active option; wraps through visible options."
      },
      %Meta.Keyboard{
        keys: "Home / End",
        description: "Moves to the first or last visible option."
      },
      %Meta.Keyboard{
        keys: "Enter",
        description:
          "Selects the active option, creates the typed value when the creatable row is active, or loads the next page when the load-more row is active; a single select closes and a multiple select stays open."
      },
      %Meta.Keyboard{
        keys: "Space",
        description:
          "Selects the active option on a non-searchable select; types a space on a searchable one."
      },
      %Meta.Keyboard{
        keys: "Escape",
        description: "Closes the list and keeps focus on the combobox input."
      },
      %Meta.Keyboard{
        keys: "Tab / Shift+Tab",
        description: "Closes the list and moves focus out."
      },
      %Meta.Keyboard{
        keys: "Backspace",
        description:
          "Removes the last tag in `display=\"tags\"` mode when the multiple search input is empty."
      },
      %Meta.Keyboard{
        keys: "Printable characters",
        description: "Runs label typeahead on a non-searchable select."
      }
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "open",
        description: "The listbox is open.",
        selector: ~s([data-element="select"][data-state="open"])
      },
      %Meta.State{
        name: "closed",
        description: "The listbox is closed.",
        selector: ~s([data-element="select"][data-state="closed"])
      },
      %Meta.State{
        name: "multiple",
        description: "The select accepts multiple values.",
        selector: ~s([data-element="select"][data-multiple])
      },
      %Meta.State{
        name: "maxed",
        description:
          "The multiple select has reached its `max`; unselected options are unavailable.",
        selector: ~s([data-element="select"][data-maxed])
      },
      %Meta.State{
        name: "creatable",
        description: "The searchable select can create values that are not in `options`.",
        selector: ~s([data-element="select"][data-creatable])
      },
      %Meta.State{
        name: "disabled",
        description: "The select is disabled.",
        selector: ~s([data-element="select"][data-disabled])
      },
      %Meta.State{
        name: "invalid",
        description: "The field has at least one error.",
        selector: ~s([data-element="select"][data-invalid])
      },
      %Meta.State{
        name: "required",
        description: "The field is required.",
        selector: ~s([data-element="select"][data-required])
      },
      %Meta.State{
        name: "empty",
        description: "The listbox has no visible option.",
        selector: ~s|[data-element="select"] [data-part="empty"]:not([hidden])|
      },
      %Meta.State{
        name: "loading",
        description: "The option list is loading.",
        selector: ~s([data-element="select"][data-loading])
      }
    ]
  end

  @impl true
  def commands do
    [
      %Meta.Command{
        name: "open",
        doc: "Opens the select.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "close",
        doc: "Closes the select.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "toggle",
        doc: "Toggles the select.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "set",
        doc:
          "Sets the selected value or values. Accepts `value` for a single select or `values` for a multiple select.",
        payload:
          "`value` string for single selects or `values` list of strings for multiple selects.",
        result: "`value` scalar for single selects or `values` list for multiple selects."
      },
      %Meta.Command{
        name: "clear",
        doc: "Clears the selection.",
        result: "`value` scalar for single selects or `values` list for multiple selects."
      }
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "on_search",
        source: :server,
        doc:
          "The event configured by the `on_search` attribute, pushed with `%{id, query, values}` after debounced search input. Requires a connected LiveView."
      },
      %Meta.Event{
        name: "on_create",
        source: :server,
        doc:
          "The event configured by the `on_create` attribute, pushed with `%{id, value, values}` after a creatable value is committed. Requires a connected LiveView."
      },
      %Meta.Event{
        name: "on_load_more",
        source: :server,
        doc:
          "The event configured by the `on_load_more` attribute, pushed with `%{id, query, values}` when the list approaches its end or the load-more row is chosen. Requires a connected LiveView."
      },
      %Meta.Event{
        name: "on_change",
        source: :server,
        doc:
          "The event configured by the `on_change` attribute, pushed with `%{id, value, values}` when the selection changes. Requires a connected LiveView."
      },
      %Meta.Event{
        name: "on_highlight",
        source: :server,
        doc:
          "The event configured by the `on_highlight` attribute, pushed with `%{id, value, values}` when the highlighted option changes while open. `value` is `nil` when no option is highlighted. Requires a connected LiveView."
      },
      %Meta.Event{
        name: "on_close",
        source: :server,
        doc:
          "The event configured by the `on_close` attribute, pushed with `%{id, value, values}` whenever an open list closes. Requires a connected LiveView."
      },
      %Meta.Event{
        name: "fl:select:change",
        source: :client,
        doc:
          "Dispatched on the root whenever the selection changes. Bubbles up the DOM. The event `detail` is a map with `id`, `value`, and `values`."
      },
      %Meta.Event{
        name: "fl:select:highlight",
        source: :client,
        doc:
          "Dispatched on the root whenever the highlighted option changes while the list is open, whether or not `on_highlight` is set. Bubbles up the DOM. The event `detail` is a map with `id`, `value`, and `values`; `value` is `nil` when no option is highlighted."
      },
      %Meta.Event{
        name: "fl:select:close",
        source: :client,
        doc:
          "Dispatched on the root whenever an open list closes, whether or not `on_close` is set. Bubbles up the DOM. The event `detail` is a map with `id`, `value`, and `values` for the current selection."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    id = derived_id(assigns)
    multiple = Map.get(assigns, :multiple, false)
    searchable = Map.get(assigns, :searchable, false)
    search_mode = if searchable, do: Map.get(assigns, :search_mode, "inline"), else: "inline"
    display = selection_display(assigns, multiple)
    max = max_value(assigns)
    tag_overflow = Map.get(assigns, :tag_overflow, "wrap")
    search_threshold = search_threshold(assigns)
    on_search = if searchable, do: Map.get(assigns, :on_search), else: nil
    creatable = searchable and Map.get(assigns, :creatable, false)
    on_create = if creatable, do: Map.get(assigns, :on_create), else: nil
    create_message = Map.get(assigns, :create_message, ~s(Create "%{query}"))
    on_load_more = Map.get(assigns, :on_load_more)
    has_more = on_load_more != nil and Map.get(assigns, :has_more, false)
    loading_more = on_load_more != nil and Map.get(assigns, :loading_more, false)
    load_more_message = Map.get(assigns, :load_more_message, "Load more")
    loading_more_message = Map.get(assigns, :loading_more_message, "Loading more")
    search_debounce = Kernel.max(0, Map.get(assigns, :search_debounce, 300) || 300)
    loading = Map.get(assigns, :loading, false)
    empty_message = Map.get(assigns, :empty_message, "No options")
    options = Map.get(assigns, :options) || []
    values = normalize_values(value_of(assigns), multiple)
    maxed = cap_reached?(values, multiple, max)
    errors = field_errors(assigns)
    label = Map.get(assigns, :label)
    label_id = "#{id}-label"
    combobox_id = "#{id}-combobox"
    listbox_id = "#{id}-listbox"
    help_id = Field.help_id(id, Map.get(assigns, :help))
    description_id = Field.description_id(id, Map.get(assigns, :description))

    described_by =
      case Field.described_by(rest(assigns), [
             description_id,
             help_id | Field.error_ids(id, errors)
           ]) do
        "" -> nil
        value -> value
      end

    %{
      root: %{
        "id" => id,
        "phx-hook" => "FlintUI.Select",
        "data-element" => "select",
        "data-part" => "root",
        "data-state" => "closed",
        "data-values" => JSON.encode!(values),
        "data-filled" => values != [],
        "data-multiple" => multiple,
        "data-max" => max,
        "data-maxed" => maxed,
        "data-searchable" => searchable,
        "data-search-mode" => search_mode,
        "data-search-threshold" => search_threshold,
        "data-on-search" => on_search,
        "data-search-debounce" => to_string(search_debounce),
        "data-creatable" => creatable,
        "data-on-create" => on_create,
        "data-create-message" => creatable && create_message,
        "data-on-load-more" => on_load_more,
        "data-has-more" => has_more,
        "data-loading-more" => loading_more,
        "data-load-more-message" => on_load_more && load_more_message,
        "data-loading-more-message" => on_load_more && loading_more_message,
        "data-loading" => loading,
        "data-empty-message" => empty_message,
        "data-display" => display,
        "data-tag-overflow" => if(multiple and display == "tags", do: tag_overflow, else: "wrap"),
        "data-clearable" => Map.get(assigns, :clearable, false),
        "data-disabled" => Map.get(assigns, :disabled, false),
        "data-invalid" => errors != [],
        "data-required" => Map.get(assigns, :required, false),
        "data-align-item-with-trigger" =>
          Map.get(assigns, :align_item_with_trigger, false) and not multiple and not searchable,
        "data-toggle-label" => toggle_label_active?(assigns),
        "data-placement" => Map.get(assigns, :placement, "bottom"),
        "data-align" => Map.get(assigns, :align, "start"),
        "data-offset" => to_string(Map.get(assigns, :offset, 4)),
        "data-name" => normalized_name(assigns),
        "data-form" => Map.get(assigns, :form),
        "data-placeholder" => Map.get(assigns, :placeholder),
        "data-search-placeholder" =>
          Map.get(assigns, :search_placeholder) || Map.get(assigns, :placeholder),
        "data-remove-label" => Map.get(assigns, :remove_label, "Remove"),
        "data-on-change" => Map.get(assigns, :on_change),
        "data-on-highlight" => Map.get(assigns, :on_highlight),
        "data-on-close" => Map.get(assigns, :on_close)
      },
      label_group: %{
        "data-part" => "label_group"
      },
      label: %{
        "data-part" => "label",
        "id" => label_id,
        "for" => combobox_id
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
        "data-part" => "description"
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
      control: %{
        "data-part" => "control",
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
      trigger: %{
        "data-part" => "trigger"
      },
      toggle_label: %{
        "data-part" => "toggle_label"
      },
      chips: %{
        "data-part" => "chips"
      },
      chip: %{
        "data-part" => "chip"
      },
      chip_label: %{
        "data-part" => "chip_label"
      },
      chip_remove: %{
        "data-part" => "chip_remove",
        "type" => "button"
      },
      chip_overflow: %{
        "data-part" => "chip_overflow",
        "role" => "status"
      },
      chip_overflow_count: %{
        "data-part" => "chip_overflow_count"
      },
      search: %{
        "data-part" => "search",
        "id" => combobox_id,
        "role" => "combobox",
        "aria-haspopup" => "listbox",
        "aria-expanded" => "false",
        "aria-controls" => listbox_id,
        "aria-autocomplete" => (searchable and search_mode == "inline") && "list",
        "aria-describedby" => described_by,
        "aria-invalid" => errors != [] && "true",
        "aria-required" => Map.get(assigns, :required, false) && "true",
        "aria-label" => Field.rest_attr(rest(assigns), :"aria-label"),
        "aria-labelledby" => Field.rest_attr(rest(assigns), :"aria-labelledby"),
        "readonly" => !searchable or search_mode == "popup",
        "disabled" => Map.get(assigns, :disabled, false),
        "autocomplete" => "off",
        "autocapitalize" => "none",
        "spellcheck" => "false"
      },
      indicator: %{
        "data-part" => "indicator",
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
      outer_suffix:
        slot_class(
          %{
            "data-part" => "outer_suffix"
          },
          assigns,
          :outer_suffix
        ),
      clear: %{
        "data-part" => "clear",
        "type" => "button",
        "aria-label" => Map.get(assigns, :clear_label, "Clear")
      },
      search_header: %{
        "data-part" => "search_header"
      },
      popup_search_icon: %{
        "data-part" => "popup_search_icon",
        "aria-hidden" => "true"
      },
      popup_search: %{
        "data-part" => "popup_search",
        "id" => "#{id}-popup-search",
        "type" => "text",
        "role" => "searchbox",
        "aria-label" => Map.get(assigns, :search_label, "Search options"),
        "aria-controls" => listbox_id,
        "aria-autocomplete" => "list",
        "autocomplete" => "off",
        "autocapitalize" => "none",
        "spellcheck" => "false",
        "disabled" => Map.get(assigns, :disabled, false)
      },
      content: %{
        "data-part" => "content",
        "popover" => "manual",
        "data-state" => "closed",
        "data-side" => Map.get(assigns, :placement, "bottom"),
        "data-align" => Map.get(assigns, :align, "start"),
        "data-empty" => options == [] and not (has_more or loading_more),
        "data-loading" => loading,
        "data-elevation" => true
      },
      header: %{
        "data-part" => "header"
      },
      separator: %{
        "data-part" => "separator",
        "role" => "separator"
      },
      listbox: %{
        "data-part" => "listbox",
        "id" => listbox_id,
        "role" => "listbox",
        "aria-labelledby" => label && label_id,
        "aria-label" => !label && Field.rest_attr(rest(assigns), :"aria-label"),
        "aria-multiselectable" => multiple && "true",
        "aria-busy" => (loading or loading_more) && "true",
        "style" => max_height_style(Map.get(assigns, :max_height))
      },
      option: %{
        "data-part" => "option",
        "role" => "option"
      },
      group: %{
        "data-part" => "group",
        "role" => "group"
      },
      group_label: %{
        "data-part" => "group_label"
      },
      option_label: %{
        "data-part" => "option_label"
      },
      option_description: %{
        "data-part" => "option_description"
      },
      option_indicator: %{
        "data-part" => "option_indicator",
        "aria-hidden" => "true"
      },
      create_option: %{
        "data-part" => "create_option",
        "role" => "option",
        "aria-selected" => "false"
      },
      create_icon: %{
        "data-part" => "create_icon",
        "aria-hidden" => "true"
      },
      create_label: %{
        "data-part" => "create_label"
      },
      load_more: %{
        "data-part" => "load_more",
        "role" => "option",
        "aria-selected" => "false"
      },
      load_more_icon: %{
        "data-part" => "load_more_icon",
        "aria-hidden" => "true"
      },
      load_more_label: %{
        "data-part" => "load_more_label"
      },
      empty: %{
        "data-part" => "empty",
        "role" => "status",
        "aria-live" => "polite"
      },
      loading: %{
        "data-part" => "loading",
        "role" => "status",
        "aria-live" => "polite"
      },
      footer: %{
        "data-part" => "footer"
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

  defp max_height_style(nil), do: nil
  defp max_height_style(height), do: "--fl-select-max-height: #{height}px"

  # A slot's `class` styles the wrapper the slot renders, matching input affixes.
  defp slot_class(attrs, assigns, slot) do
    case Map.get(assigns, slot) do
      [entry | _] -> Field.put_present(attrs, "class", Map.get(entry, :class))
      _ -> attrs
    end
  end

  defp toggle_label_active?(assigns) do
    toggle_label = Map.get(assigns, :toggle_label, [])
    toggle = Map.get(assigns, :toggle, [])
    multiple = Map.get(assigns, :multiple, false)
    searchable = Map.get(assigns, :searchable, false)
    search_mode = Map.get(assigns, :search_mode, "inline")
    display = selection_display(assigns, multiple)

    toggle_label != [] and toggle == [] and not (multiple and display == "tags") and
      not (searchable and search_mode == "inline")
  end

  # A generated wrapper forwards every optional slot, so an unfilled one still
  # arrives as a one-entry list whose rendered output is blank. Treat blank
  # output as absent so the wrappers around the slots are skipped.
  defp present?(nil), do: false

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end

  # The public attrs are also the docs API, so keep `doc: false` on internal
  # connectors only.
  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  # The styled wrapper puts its presentational hooks on the field root while the
  # caller's global attributes stay on the root element. This connector is
  # internal, like the input's `root_attrs`.
  attr :root_attrs, :map, default: %{}, doc: false

  attr :id, :any,
    default: nil,
    doc:
      "The component id. Derived from `field` or `name` when possible; pass a unique id when two selects share a name,
      and a stable id for a standalone select that is re-rendered while open."

  attr :name, :any,
    doc:
      "The form parameter name. `multiple` appends `[]` when missing. Derived from `field` when omitted."

  attr :value, :any,
    doc:
      "The selected value, or a list of selected values when `multiple`. Derived from `field` when omitted."

  attr :field, Phoenix.HTML.FormField,
    doc: "A form field struct retrieved from the form, for example `@form[:country]`."

  attr :options, :list,
    default: [],
    doc:
      "The selectable options as maps or keyword lists with `value`, `label`, `description`, `keywords`, `group`, and `disabled` keys."

  attr :label, :string,
    default: nil,
    doc: "The field label, associated with the combobox input."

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

  attr :placeholder, :string,
    default: nil,
    doc: "Text shown when nothing is selected."

  attr :search_placeholder, :string,
    default: nil,
    doc: "Text shown while searching. Falls back to `placeholder`."

  attr :search_label, :string,
    default: "Search options",
    doc: "The accessible name of the popup search field when `search_mode` is `popup`."

  attr :empty_message, :string,
    default: "No options",
    doc:
      "The message shown when the list has no visible option. `%{query}` is replaced with the current search query."

  attr :create_message, :string,
    default: ~s(Create "%{query}"),
    doc:
      "The text of the inline create row. `%{query}` is replaced with the trimmed search query. Only used when `creatable` is set."

  attr :clear_label, :string,
    default: "Clear",
    doc: "The accessible name of the clear button."

  attr :remove_label, :string,
    default: "Remove",
    doc: "The prefix for each chip remove button's accessible name."

  attr :multiple, :boolean,
    default: false,
    doc: "Whether the select accepts multiple values."

  attr :display, :string,
    default: "text",
    values: ~w(text tags),
    doc:
      "How selected values render when `multiple`: `text` joins labels with commas, `tags` renders removable tags. Ignored for a single select."

  attr :max, :integer,
    default: nil,
    doc:
      "Maximum number of values a multiple select accepts. Once reached, unselected options are unavailable until a value is removed. Ignored for a single select."

  attr :tag_overflow, :string,
    default: "wrap",
    values: ~w(wrap collapse),
    doc:
      "How tags handle a row that runs out of room: `wrap` starts another row, `collapse` keeps one row and shows a `+n`
      tag with the hidden count. Only affects `multiple` with `display=\"tags\"`."

  attr :searchable, :boolean,
    default: false,
    doc: "Whether the select filters options as the user types."

  attr :creatable, :boolean,
    default: false,
    doc:
      "Whether a searchable select lets users create values that are not in `options`. Adds an inline create row to the listbox. Requires `searchable`."

  attr :search_mode, :string,
    default: "inline",
    values: ~w(inline popup),
    doc:
      "Where the search field lives when `searchable`: `inline` edits the combobox input and `popup` keeps the selected state
      in the trigger and filters from a field at the top of the list. Only affects `searchable`."

  attr :search_threshold, :integer,
    default: 0,
    doc:
      "Minimum query length before filtering starts. Below the threshold the full list stays visible. `0` filters immediately."

  attr :on_search, :string,
    default: nil,
    doc:
      "The LiveView event pushed with `%{id, query, values}` after a debounced search. Setting it disables client-side
      filtering and asks the server to own the option list. Requires `searchable`."

  attr :on_create, :string,
    default: nil,
    doc:
      "The LiveView event pushed with `%{id, value, values}` after a creatable value is committed. Requires `creatable`."

  attr :on_load_more, :string,
    default: nil,
    doc:
      "The LiveView event pushed with `%{id, query, values}` when the list approaches its end, or when the load-more row is chosen. Enables the load-more row."

  attr :has_more, :boolean,
    default: false,
    doc:
      "Whether more options are available. Shows the load-more row at the end of the listbox. Only used with `on_load_more`."

  attr :loading_more, :boolean,
    default: false,
    doc:
      "Whether the next page is loading. Marks the load-more row busy and prevents another request until the server clears it. Only used with `on_load_more`."

  attr :load_more_message, :string,
    default: "Load more",
    doc: "The text of the load-more row. Only used with `on_load_more`."

  attr :loading_more_message, :string,
    default: "Loading more",
    doc: "The text of the load-more row while `loading_more` is set."

  attr :search_debounce, :integer,
    default: 300,
    doc:
      "Milliseconds to wait after the last search input before pushing `on_search`. `0` pushes immediately."

  attr :loading, :boolean,
    default: false,
    doc:
      "Whether the option list is loading. Shows the loading row, hides the options, and marks the listbox busy."

  attr :loading_message, :string,
    default: "Loading options",
    doc:
      "The default text shown in the loading row. Replace the row with the `:loading_indicator` slot."

  attr :clearable, :boolean,
    default: false,
    doc: "Whether to render a clear button while a value is selected."

  attr :disabled, :boolean,
    default: false,
    doc: "Whether the select is disabled."

  attr :required, :boolean,
    default: false,
    doc:
      "Whether the field is required. Exposed with `aria-required`; server validation remains the source of truth."

  attr :max_height, :integer,
    default: nil,
    doc: "Maximum height of the listbox in pixels. The styled theme defaults it to 20rem."

  attr :placement, :string,
    default: "bottom",
    values: ~w(top bottom left right),
    doc: "Preferred side of the control. The list flips when it does not fit."

  attr :align, :string,
    default: "start",
    values: ~w(start center end),
    doc: "Preferred alignment along the side. The list shifts to stay inside the viewport."

  attr :offset, :integer,
    default: 4,
    doc: "Gap between the control and the listbox, in pixels."

  attr :align_item_with_trigger, :boolean,
    default: false,
    doc:
      "Whether the list opens with the selected option over the control, like a native menu. Applies to single, non-searchable selects and falls back to normal positioning for touch or pen input, arrow-key opens at an edge, and lists that do not fit in the viewport."

  attr :form, :string,
    default: nil,
    doc: "The form id for the hidden inputs when the select is rendered outside its form."

  attr :on_change, :string,
    default: nil,
    doc:
      "The server event pushed when the selection changes. The payload is a map with `id`, `value`, and `values`."

  attr :on_highlight, :string,
    default: nil,
    doc:
      "The server event pushed when the highlighted option changes while the list is open. The payload is a map with `id`, `value`, and `values`. `value` is the highlighted option's value, or `nil` when no option is highlighted. Highlighting never changes the selection and the initial highlight when opening is not pushed. Requires a connected LiveView."

  attr :on_close, :string,
    default: nil,
    doc:
      "The server event pushed whenever an open list closes, including after a selection, `Escape`, an outside click, `Tab`, or a JS command. The payload is a map with `id`, `value`, and `values` for the committed selection. `on_change` is pushed before `on_close` when selecting an option closes the list. Requires a connected LiveView."

  attr :rest, :global,
    doc: "Additional HTML and LiveView attributes, rendered on the root element."

  slot :option,
    doc:
      "Replaces the label and description content of every option while keeping the selection check indicator. The block receives the normalized option map, including `selected`."

  slot :tag,
    doc:
      "Replaces the inner content of each tag when `display=\"tags\"`. The block receives the normalized option map. The base keeps the tag
      wrapper and remove button; keep the slot presentational, because the hook clones it for newly selected values."

  slot :toggle,
    doc:
      "Replaces the visible control. The block runs once per option plus a placeholder item and receives the option map with the default
      clear and indicator attributes. Only the selected item is displayed; the hook moves `data-selected` on selection. The base keeps the combobox input,
      focus, ARIA, keyboard, popup, and hidden form inputs; the slot owns the control chrome. Requires `search_mode=\"popup\"` when `searchable`."

  slot :toggle_label,
    doc:
      "Replaces only the selected-value content inside the default control chrome. The block runs once per option plus a placeholder item,
      receives the option map and field-level values, and the hook moves `data-selected` on selection. For multiple selects without
      `display=\"tags\"`, every selected value renders its own item. Requires `search_mode=\"popup\"` when `searchable`. Use `:tag` for chips."

  slot :inner_prefix,
    doc:
      "Content inside the control border, before the trigger. Keep it decorative or textual; use `:outer_prefix` for interactive content." do
    attr :class, :any, doc: "Additional classes for the inner prefix wrapper."
  end

  slot :inner_suffix,
    doc:
      "Content inside the control border, after the trigger. Replaces the default chevron indicator; keep it decorative or textual." do
    attr :class, :any, doc: "Additional classes for the inner suffix wrapper."
  end

  slot :outer_prefix,
    doc:
      "Content outside the control border, before the control. It may contain interactive content." do
    attr :class, :any, doc: "Additional classes for the outer prefix wrapper."
  end

  slot :outer_suffix,
    doc:
      "Content outside the control border, after the control. It may contain interactive content." do
    attr :class, :any, doc: "Additional classes for the outer suffix wrapper."
  end

  slot :header,
    doc:
      "Content rendered above the listbox, inside the popup, and separated from the options by a divider."

  slot :footer,
    doc:
      "Content rendered below the listbox, inside the popup, and separated from the options by a divider."

  slot :empty,
    doc: "Content shown when the list has no visible option. Replaces `empty_message`."

  slot :loading_indicator,
    doc:
      "Replaces the default loading row content. The base keeps the status wrapper and its `hidden` state."

  @impl true
  def render(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, id: assigns[:id] || field.id, errors: errors)
    |> assign_new(:name, fn ->
      if assigns[:multiple] and not String.ends_with?(field.name, "[]") do
        field.name <> "[]"
      else
        field.name
      end
    end)
    |> assign_new(:value, fn -> field.value end)
    |> render()
  end

  def render(assigns) do
    assigns = prepare(assigns)

    ~H"""
    <% inner_prefix = render_slot(@inner_prefix) %>
    <% inner_suffix = render_slot(@inner_suffix) %>
    <% outer_prefix = render_slot(@outer_prefix) %>
    <% outer_suffix = render_slot(@outer_suffix) %>

    <div {@rest} {@flint_parts[:root]} {@root_attrs}>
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

        <p :if={Field.present?(@description)} id={@description_id} {@flint_parts[:description]}>
          {@description}
        </p>
      </div>

      <div {@flint_parts[:row]}>
        <span :if={present?(outer_prefix)} {@flint_parts[:outer_prefix]}>
          {outer_prefix}
        </span>
        <div {@flint_parts[:control]}>
          <span :if={present?(inner_prefix)} {@flint_parts[:inner_prefix]}>
            {inner_prefix}
          </span>
          <%= if @toggle == [] do %>
            <div {@flint_parts[:trigger]}>
              <span :if={@multiple and @display == "tags"} {@flint_parts[:chips]}>
                <span
                  :for={option <- @selected_options}
                  {@flint_parts[:chip]}
                  data-value={option.value}
                >
                  <%= if @tag == [] do %>
                    <span {@flint_parts[:chip_label]}>{option.label}</span>
                  <% else %>
                    {render_slot(@tag, option)}
                  <% end %>
                  <button
                    :if={!@disabled}
                    {@flint_parts[:chip_remove]}
                    data-value={option.value}
                    aria-label={"#{@remove_label} #{option.label}"}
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
                </span>
                <span
                  :if={@display == "tags" and @tag_overflow == "collapse" and @selected_options != []}
                  {@flint_parts[:chip_overflow]}
                  hidden
                >
                  +<span {@flint_parts[:chip_overflow_count]}>0</span>
                </span>
              </span>

              <span :if={@toggle_label_active} {@flint_parts[:toggle_label]}>
                <span
                  :for={toggle <- @toggle_items}
                  data-part="toggle_label_item"
                  data-value={toggle.value}
                  data-selected={toggle.selected}
                >
                  {render_slot(@toggle_label, toggle)}
                </span>
              </span>

              <input
                type="text"
                {@flint_parts[:search]}
                value={@input_value}
                placeholder={@input_placeholder}
              />
            </div>

            <button
              :if={@clearable}
              {@flint_parts[:clear]}
              hidden={@values == [] or @disabled}
              disabled={@disabled}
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

            <span :if={not present?(inner_suffix)} {@flint_parts[:indicator]}>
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
          <% else %>
            <div {@flint_parts[:trigger]}>
              <span
                :for={toggle <- @toggle_items}
                data-part="toggle_label_item"
                data-value={toggle.value}
                data-selected={toggle.selected}
              >
                {render_slot(@toggle, toggle)}
              </span>
              <input
                type="text"
                {@flint_parts[:search]}
                value={@input_value}
                placeholder={@input_placeholder}
              />
            </div>
          <% end %>
          <span :if={present?(inner_suffix)} {@flint_parts[:inner_suffix]}>
            {inner_suffix}
          </span>
        </div>
        <span :if={present?(outer_suffix)} {@flint_parts[:outer_suffix]}>
          {outer_suffix}
        </span>
      </div>

      <template
        :for={option <- @tag_options}
        :if={@multiple and @display == "tags" and @tag != []}
        data-select-tag-template
        data-value={option.value}
      >
        {render_slot(@tag, option)}
      </template>

      <div {@flint_parts[:content]}>
        <div
          :if={@searchable and @search_mode == "popup"}
          {@flint_parts[:search_header]}
        >
          <span {@flint_parts[:popup_search_icon]}>
            <svg viewBox="0 0 24 24" fill="none" width="16" height="16" focusable="false">
              <circle cx="11" cy="11" r="7" stroke="currentColor" stroke-width="2" />
              <path
                d="m16.5 16.5 4 4"
                stroke="currentColor"
                stroke-linecap="round"
                stroke-width="2"
              />
            </svg>
          </span>
          <input {@flint_parts[:popup_search]} />
        </div>
        <div :if={@header != []} {@flint_parts[:header]}>{render_slot(@header)}</div>
        <div :if={@header != []} {@flint_parts[:separator]}></div>

        <div {@flint_parts[:listbox]}>
          <%= for group <- option_groups(@options) do %>
            <%= if group.label do %>
              <div
                {@flint_parts[:group]}
                id={group.id}
                role="group"
                aria-labelledby={"#{group.id}-label"}
              >
                <div {@flint_parts[:group_label]} id={"#{group.id}-label"}>{group.label}</div>
                <.option_row
                  :for={option <- group.options}
                  option={option}
                  option_slot={@option}
                  flint_parts={@flint_parts}
                />
              </div>
            <% else %>
              <.option_row
                :for={option <- group.options}
                option={option}
                option_slot={@option}
                flint_parts={@flint_parts}
              />
            <% end %>
          <% end %>

          <div
            :if={@creatable}
            {@flint_parts[:create_option]}
            id={"#{@id}-create-option"}
            hidden
          >
            <span {@flint_parts[:create_icon]}>
              <svg viewBox="0 0 24 24" fill="none" width="16" height="16">
                <path
                  d="M12 5v14M5 12h14"
                  stroke="currentColor"
                  stroke-linecap="round"
                  stroke-width="2"
                />
              </svg>
            </span>
            <span {@flint_parts[:create_label]}></span>
          </div>

          <div
            :if={@on_load_more}
            {@flint_parts[:load_more]}
            id={"#{@id}-load-more"}
            aria-disabled={@loading_more && "true"}
            data-loading-more={@loading_more}
            hidden={not (@has_more or @loading_more)}
          >
            <span {@flint_parts[:load_more_icon]}>
              <svg
                data-load-more-chevron
                viewBox="0 0 24 24"
                fill="none"
                width="16"
                height="16"
                hidden={@loading_more}
              >
                <path
                  d="m6 9 6 6 6-6"
                  stroke="currentColor"
                  stroke-width="2"
                  stroke-linecap="round"
                  stroke-linejoin="round"
                />
              </svg>
              <svg
                data-load-more-spinner
                viewBox="0 0 24 24"
                fill="none"
                width="16"
                height="16"
                hidden={!@loading_more}
              >
                <circle
                  cx="12"
                  cy="12"
                  r="9"
                  stroke="currentColor"
                  stroke-width="2"
                  opacity="0.25"
                />
                <path
                  d="M21 12a9 9 0 0 0-9-9"
                  stroke="currentColor"
                  stroke-width="2"
                  stroke-linecap="round"
                />
              </svg>
            </span>
            <span {@flint_parts[:load_more_label]}>
              {if @loading_more, do: @loading_more_message, else: @load_more_message}
            </span>
          </div>
        </div>

        <div {@flint_parts[:loading]} hidden={!@loading}>
          <%= if @loading_indicator == [] do %>
            <svg viewBox="0 0 24 24" fill="none" width="16" height="16" aria-hidden="true">
              <circle
                cx="12"
                cy="12"
                r="9"
                stroke="currentColor"
                stroke-width="2"
                opacity="0.25"
              />
              <path
                d="M21 12a9 9 0 0 0-9-9"
                stroke="currentColor"
                stroke-width="2"
                stroke-linecap="round"
              />
            </svg>
            <span>{@loading_message}</span>
          <% else %>
            {render_slot(@loading_indicator)}
          <% end %>
        </div>

        <div
          {@flint_parts[:empty]}
          data-custom={@empty != []}
          hidden={@options != [] or @loading or @has_more or @loading_more}
        >
          <%= if @empty == [] do %>
            {@empty_message}
          <% else %>
            {render_slot(@empty)}
          <% end %>
        </div>

        <div :if={@footer != []} {@flint_parts[:separator]}></div>
        <div :if={@footer != []} {@flint_parts[:footer]}>{render_slot(@footer)}</div>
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

      <input
        :if={@name && !@multiple}
        type="hidden"
        name={@name}
        value={@single_hidden_value}
        data-select-value
        disabled={@disabled}
        form={@form}
      />

      <input
        :for={value <- @values}
        :if={@name && @multiple}
        type="hidden"
        name={@name}
        value={value}
        data-select-value
        disabled={@disabled}
        form={@form}
      />
    </div>
    """
  end

  defp option_row(assigns) do
    ~H"""
    <div
      {@flint_parts[:option]}
      id={@option.id}
      aria-selected={to_string(@option.selected)}
      aria-disabled={(@option.disabled or @option.blocked) && "true"}
      aria-label={@option.label}
      aria-describedby={@option.description && @option_slot == [] && @option.description_id}
      data-value={@option.value}
      data-label={@option.label}
      data-description={@option.description}
      data-keywords={Enum.join(@option.keywords, " ")}
      data-group={@option.group}
      data-disabled={@option.disabled}
      data-index={@option.index}
      data-custom={@option_slot != []}
    >
      <%= if @option_slot == [] do %>
        <span {@flint_parts[:option_label]}>{@option.label}</span>
        <span
          :if={@option.description}
          id={@option.description_id}
          {@flint_parts[:option_description]}
        >
          {@option.description}
        </span>
      <% else %>
        {render_slot(@option_slot, @option)}
      <% end %>
      <span {@flint_parts[:option_indicator]}>
        <svg viewBox="0 0 24 24" fill="none" width="16" height="16">
          <path
            d="M5 12.6 10 17.2 19 6.8"
            stroke="currentColor"
            stroke-width="2.8"
            stroke-linecap="round"
            stroke-linejoin="round"
          />
        </svg>
      </span>
    </div>
    """
  end

  defp option_groups(options) do
    options
    |> Enum.chunk_by(& &1.group)
    |> Enum.map(fn [first | _] = group_options ->
      %{label: first.group, id: first.group_id, options: group_options}
    end)
  end

  defp prepare(assigns) do
    root_id = Map.get(assigns, :id) || assigns[:flint_parts][:root]["id"]
    multiple = Map.get(assigns, :multiple, false)
    searchable = Map.get(assigns, :searchable, false)
    search_mode = Map.get(assigns, :search_mode, "inline")
    creatable = Map.get(assigns, :creatable, false)
    toggle = Map.get(assigns, :toggle, [])
    toggle_label = Map.get(assigns, :toggle_label, [])
    on_load_more = Map.get(assigns, :on_load_more)
    has_more = on_load_more != nil and Map.get(assigns, :has_more, false)
    loading_more = on_load_more != nil and Map.get(assigns, :loading_more, false)
    display = selection_display(assigns, multiple)
    max = max_value(assigns)
    values = normalize_values(value_of(assigns), multiple)
    maxed = cap_reached?(values, multiple, max)
    errors = Field.translate_errors(Map.get(assigns, :errors) || [])
    options = normalize_options(Map.get(assigns, :options) || [])

    if creatable and not searchable do
      raise ArgumentError,
            "creatable requires searchable; a free-text value needs an editable search field"
    end

    if creatable and toggle != [] do
      raise ArgumentError,
            "creatable cannot be combined with the :toggle slot; custom toggle items are rendered per option"
    end

    if toggle != [] and searchable and search_mode == "inline" do
      raise ArgumentError,
            "the :toggle slot requires search_mode=\"popup\" when searchable; inline search needs the visible combobox input"
    end

    if creatable and toggle == [] and toggle_label != [] and not (multiple and display == "tags") do
      raise ArgumentError,
            "creatable cannot be combined with the :toggle_label slot; custom toggle label items are rendered per option"
    end

    if toggle == [] and toggle_label != [] and searchable and search_mode == "inline" do
      raise ArgumentError,
            "the :toggle_label slot requires search_mode=\"popup\" when searchable; inline search needs the visible combobox input"
    end

    options =
      options
      |> Enum.chunk_by(& &1.group)
      |> Enum.with_index()
      |> Enum.flat_map(fn {chunk, group_index} ->
        Enum.map(chunk, fn option ->
          Map.put(option, :group_id, option.group && "#{root_id}-group-#{group_index}")
        end)
      end)
      |> Enum.with_index()
      |> Enum.map(fn {option, index} ->
        selected = option.value in values

        option
        |> Map.put(:index, index)
        |> Map.put(:id, "#{root_id}-option-#{index}")
        |> Map.put(:selected, selected)
        |> Map.put(:blocked, maxed and not selected)
        |> Map.put(:description_id, "#{root_id}-option-#{index}-description")
      end)

    label = Map.get(assigns, :label)
    name = normalized_name(assigns)
    placeholder = Map.get(assigns, :placeholder)

    selected_options =
      Enum.map(values, fn value ->
        Enum.find(options, &(&1.value == value)) ||
          %{
            value: value,
            label: value,
            description: nil,
            keywords: [],
            disabled: false,
            group: nil,
            group_id: nil,
            index: nil,
            id: nil,
            selected: true,
            description_id: nil
          }
      end)

    selected_value =
      case values do
        [] -> ""
        [value | _] -> Enum.find_value(options, value, &(&1.value == value && &1.label))
      end

    selected_text = Enum.map_join(selected_options, ", ", & &1.label)
    tag_options = Enum.uniq_by(options ++ selected_options, & &1.value)
    disabled = Map.get(assigns, :disabled, false)

    flint_parts =
      if toggle == [] do
        assigns[:flint_parts]
      else
        control =
          assigns[:flint_parts][:control]
          |> Map.delete("data-field-control")
          |> Map.put("data-custom-toggle", true)

        Map.put(assigns[:flint_parts], :control, control)
      end

    clear =
      if values == [] or disabled do
        Map.put(flint_parts[:clear], "hidden", true)
      else
        Map.delete(flint_parts[:clear], "hidden")
      end

    toggle_common = %{
      values: values,
      selected_options: selected_options,
      placeholder: placeholder,
      multiple: multiple,
      disabled: disabled,
      clear: clear,
      indicator: flint_parts[:indicator]
    }

    toggle_items =
      [
        Map.merge(toggle_common, %{
          label: nil,
          value: nil,
          description: nil,
          keywords: [],
          selected: values == [],
          option_disabled: false
        })
      ] ++
        Enum.map(tag_options, fn option ->
          Map.merge(toggle_common, %{
            label: option.label,
            value: option.value,
            description: option.description,
            keywords: option.keywords,
            selected: option.selected,
            option_disabled: option.disabled
          })
        end)

    input_value =
      cond do
        multiple and display == "tags" -> ""
        multiple -> selected_text
        true -> selected_value
      end

    input_placeholder =
      cond do
        multiple and values != [] -> nil
        true -> placeholder
      end

    assign(assigns,
      id: root_id,
      name: name,
      multiple: multiple,
      searchable: searchable,
      creatable: creatable and searchable,
      display: display,
      clearable: Map.get(assigns, :clearable, false),
      disabled: disabled,
      values: values,
      options: options,
      selected_options: selected_options,
      tag_options: tag_options,
      input_value: input_value,
      input_placeholder: input_placeholder,
      single_hidden_value: List.first(values) || "",
      errors: errors,
      help_id: Field.help_id(root_id, Map.get(assigns, :help)),
      description_id: Field.description_id(root_id, Map.get(assigns, :description)),
      form: Map.get(assigns, :form),
      label: label,
      sublabel: Map.get(assigns, :sublabel),
      hint: Map.get(assigns, :hint),
      description: Map.get(assigns, :description),
      help: Map.get(assigns, :help),
      placeholder: placeholder,
      empty_message: Map.get(assigns, :empty_message, "No options"),
      loading: Map.get(assigns, :loading, false),
      loading_message: Map.get(assigns, :loading_message, "Loading options"),
      on_load_more: on_load_more,
      has_more: has_more,
      loading_more: loading_more,
      load_more_message: Map.get(assigns, :load_more_message, "Load more"),
      loading_more_message: Map.get(assigns, :loading_more_message, "Loading more"),
      clear_label: Map.get(assigns, :clear_label, "Clear"),
      remove_label: Map.get(assigns, :remove_label, "Remove"),
      on_change: Map.get(assigns, :on_change),
      flint_parts: flint_parts,
      toggle_items: toggle_items,
      toggle_label_active: toggle_label_active?(assigns),
      root_attrs: Map.get(assigns, :root_attrs, %{})
    )
  end

  defp derived_id(assigns) do
    case Map.get(assigns, :id) do
      id when is_binary(id) and id != "" ->
        id

      _ ->
        case field_id(assigns) do
          id when is_binary(id) and id != "" -> id
          _ -> name_id(assigns) || FlintUI.API.use_id("fl-select")
        end
    end
  end

  defp name_id(assigns) do
    case normalized_name(assigns) do
      nil ->
        nil

      name ->
        case name |> String.replace(~r/[^A-Za-z0-9_-]+/, "-") |> String.trim("-") do
          "" -> nil
          slug -> "fl-select-" <> slug
        end
    end
  end

  defp field_id(%{field: %Phoenix.HTML.FormField{id: id}}), do: id
  defp field_id(_assigns), do: nil

  defp normalized_name(assigns) do
    name = Map.get(assigns, :name) || field_name(assigns)

    case name do
      nil ->
        nil

      name ->
        name = to_string(name)

        if Map.get(assigns, :multiple, false) and not String.ends_with?(name, "[]") do
          name <> "[]"
        else
          name
        end
    end
  end

  defp field_name(%{field: %Phoenix.HTML.FormField{name: name}}), do: name
  defp field_name(_assigns), do: nil

  defp value_of(assigns) do
    case Map.fetch(assigns, :value) do
      {:ok, value} ->
        value

      :error ->
        case Map.get(assigns, :field) do
          %Phoenix.HTML.FormField{value: value} -> value
          _ -> nil
        end
    end
  end

  defp selection_display(assigns, true) do
    if Map.get(assigns, :display, "text") == "tags", do: "tags", else: "text"
  end

  defp selection_display(_assigns, false), do: "text"

  defp max_value(assigns) do
    case Map.get(assigns, :max) do
      max when is_integer(max) and max > 0 -> max
      _ -> nil
    end
  end

  defp search_threshold(assigns) do
    case Map.get(assigns, :search_threshold, 0) do
      threshold when is_integer(threshold) and threshold > 0 -> threshold
      _ -> 0
    end
  end

  defp cap_reached?(_values, false, _max), do: false
  defp cap_reached?(_values, _multiple, nil), do: false
  defp cap_reached?(values, true, max), do: length(values) >= max

  defp normalize_values(nil, _multiple), do: []

  defp normalize_values(value, true) do
    value
    |> List.wrap()
    |> Enum.map(&to_string/1)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp normalize_values(value, false) when is_list(value) do
    case List.first(value) do
      nil -> []
      value -> normalize_values(value, false)
    end
  end

  defp normalize_values(value, false) do
    case to_string(value) do
      "" -> []
      value -> [value]
    end
  end

  defp normalize_options(options) do
    options
    |> Enum.map(fn option ->
      value = option_get(option, :value)

      if value in [nil, ""] do
        raise ArgumentError, "select options require a non-empty :value, got: #{inspect(option)}"
      end

      %{
        value: to_string(value),
        label: option_label(option, value),
        description: option_description(option),
        keywords: option_keywords(option),
        disabled: option_get(option, :disabled) == true,
        group: option_group(option)
      }
    end)
  end

  defp option_group(option) do
    case option_get(option, :group) do
      group when group in [nil, ""] -> nil
      group -> to_string(group)
    end
  end

  defp option_description(option) do
    case option_get(option, :description) do
      description when description in [nil, ""] -> nil
      description -> to_string(description)
    end
  end

  defp option_label(option, value) do
    case option_get(option, :label) do
      label when label in [nil, ""] -> to_string(value)
      label -> to_string(label)
    end
  end

  defp option_keywords(option) do
    option
    |> option_get(:keywords)
    |> List.wrap()
    |> Enum.map(&to_string/1)
  end

  defp option_get(option, key) when is_map(option) do
    Map.get(option, key) || Map.get(option, Atom.to_string(key))
  end

  defp option_get(option, key) when is_list(option), do: Keyword.get(option, key)
  defp option_get(_option, _key), do: nil

  defp field_errors(%{field: %Phoenix.HTML.FormField{} = field}) do
    if Phoenix.Component.used_input?(field), do: Field.translate_errors(field.errors), else: []
  end

  defp field_errors(assigns), do: Field.translate_errors(Map.get(assigns, :errors) || [])

  defp rest(assigns), do: Map.get(assigns, :rest, %{})

  @doc """
  Opens the select with the given DOM id from a `Phoenix.LiveView.JS` command
  or a LiveView socket.

  The command targets the select root, so it works from any element:

      <FlintUI.button phx-click={FlintUI.open_select("country")}>Choose a country</FlintUI.button>
  """
  def open_select(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :select, id, :open)
  end

  @doc """
  Closes the select with the given DOM id from a `Phoenix.LiveView.JS` command
  or a LiveView socket.
  """
  def close_select(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :select, id, :close)
  end

  @doc """
  Toggles the select with the given DOM id from a `Phoenix.LiveView.JS` command
  or a LiveView socket.
  """
  def toggle_select(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :select, id, :toggle)
  end

  @doc """
  Sets the select value from a `Phoenix.LiveView.JS` command or a LiveView
  socket.

  Pass a single value for a single select or a list of values for a multiple
  select. Unknown values are kept, so a server may set a value whose option is
  not currently rendered. The command respects `disabled`.
  """
  def set_select(target \\ %JS{}, id, value)

  def set_select(target, id, value) when is_binary(value) do
    FlintUI.Command.dispatch(target, :select, id, :set, %{value: value})
  end

  def set_select(target, id, values) when is_list(values) do
    FlintUI.Command.dispatch(target, :select, id, :set, %{values: values})
  end

  @doc """
  Clears the select value from a `Phoenix.LiveView.JS` command or a LiveView
  socket.
  """
  def clear_select(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :select, id, :clear)
  end
end
