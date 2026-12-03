# Select / Combobox implementation plan

Status: v1 and v2 server search implemented in source and docs; pending release.
Keep this file until the component ships, then delete it (the contract now lives
in `@moduledoc` and the docs page).

## Decision summary

- Ship one component named **`select`**. It is the custom, JS-enhanced select.
  The native `<select>` remains `FlintUI.input type="select"` and stays the
  progressive-enhancement option.
- Use a **data-driven `options` list**, not a compound `select_option` family.
  Filtering, typeahead, roving active state, and form value serialization all
  need one owner of the option list. A `:option` slot covers custom option
  content without splitting behavior across modules.
- One component covers single, multiple, searchable/typeahead, clearable, and
  (later) creatable modes. Do not ship separate `combobox`, `autocomplete`, and
  `multiselect` components.
- Follow the [WAI-ARIA combobox pattern](https://www.w3.org/WAI/ARIA/apg/patterns/combobox/)
  with a single focus owner and `aria-activedescendant`; options are never
  focusable.
- Keep the server as the source of truth. Render a `data-values` state hook plus
  hidden inputs; the hook mutates the hidden inputs and dispatches a form change
  so LiveView sees the value.
- Scope v1 to single/multiple + search + clear + disabled options + custom option
  rendering. `searchable` covers the typeahead/autocomplete-filtering use case;
  `creatable` is only for accepting values that are not in the option list.
- v2 adds server-driven search through `on_search`, with debouncing, an explicit
  `loading` state, and a query-preservation/reconciliation contract.
- Defer groups, creatable options, pagination, and virtualization.

## Why `select`

Users ask for "a select", and every reference implementation exposes it under
that name. "Combobox" is the ARIA mechanism, not the product concept. The native
control keeps the name `input type="select"` because it is an input type, and the
docs cross-link the two: use the native control for simple forms and no-JS
fallbacks; use `FlintUI.select` when you need custom option content, filtering,
tags, or a fully styled popup.

Do not add a `combobox` alias. It would create two names for one API and force
the docs to explain the difference.

### What the prior art implies

- **Flux UI / Fluxon UI** keep the authoring surface small: one root, options as
  children or a list, `searchable`/`clearable` flags. That is the ergonomics
  target.
- **Nuxt UI / Mantine** are data-driven (`items`/`data`) and expose `multiple`,
  `searchable`, `clearable`, `nothingFound`, and option metadata. That confirms
  `options` as the primary API rather than a fully compound one.
- **Bits UI** is the compound primitive (`Root`, `Trigger`, `Content`, `Item`).
  It is excellent for headless React/Vue, but in a server-rendered Phoenix
  component it would spread selection, filtering, and form state across modules
  that cannot easily share context. The `:option` render slot gets most of the
  composition benefit without that cost.
- **Web Awesome** is a custom element with light-DOM options. The web-component
  packaging is not applicable here, but its `multiple`/`filter`/`allow-create`
  split matches the phased scope.
- **Tailwind Plus** is a styled recipe, not a behavior contract. It reinforces
  that the value here is the keyboard/ARIA/form behavior, not another visual
  skin.

## Public API

```heex
<FlintUI.select
  field={@form[:country]}
  label="Country"
  hint="Where you pay tax."
  placeholder="Select a country"
  options={@countries}
  searchable
  clearable
  max_height={320}
/>
```

Multiple values render comma-separated by default; add `display="tags"` for
removable tags:

```heex
<FlintUI.select
  field={@form[:tags]}
  label="Tags"
  options={@tags}
  multiple
  display="tags"
  searchable
  clearable
  placeholder="Add tags"
/>
```

Custom option body (the wrapper, roles, selection, and keyboard behavior stay
with the base component):

```heex
<FlintUI.select field={@form[:member]} label="Member" options={@members}>
  <:option :let={option}>
    <span class="fl-inline-flex fl-items-center fl-gap-sm">
      <FlintUI.avatar name={option.label} size="xs" />
      {option.label}
    </span>
  </:option>
  <:empty>No matches</:empty>
</FlintUI.select>
```

### Attributes (v1)

| Attribute | Type | Default | Notes |
| --- | --- | --- | --- |
| `field` | `Phoenix.HTML.FormField` | — | Derives `id`, `name`, `value`, and errors. |
| `id` | string | generated | Root id. The combobox is `<id>-combobox`, the listbox `<id>-listbox`, options `<id>-option-<index>`. |
| `name` | any | from `field` | Hidden input name. `multiple` appends `[]` when missing. |
| `value` | any | from `field` | Single value, or a list when `multiple`. |
| `options` | list | `[]` | See the options contract below. |
| `label` | string | `nil` | Rendered as `<label for="<id>-combobox">`. |
| `hint` | string | `nil` | Linked with `aria-describedby`. |
| `errors` | list | `[]` | Same translation contract as `FlintUI.input`. |
| `placeholder` | string | `nil` | Shown when nothing is selected. |
| `search_placeholder` | string | falls back to `placeholder` | Shown while searching. |
| `empty_message` | string | `"No options"` | Shown when the list has no visible options. |
| `clear_label` | string | `"Clear"` | Accessible name of the clear button. |
| `remove_label` | string | `"Remove"` | Prefix for each tag remove button: `"Remove <label>"`. |
| `multiple` | boolean | `false` | List value. Keeps the popup open after a selection. |
| `display` | string | `"text"` | `text` joins labels with commas; `tags` renders removable tags. Only affects `multiple`. |
| `tag_overflow` | string | `"wrap"` | `wrap` starts another row; `collapse` keeps one row and shows a `+n` tag for the hidden selections. Only affects `multiple` with `display="tags"`. |
| `max` | integer | `nil` | Caps selected values. At the cap, unselected options are unavailable. Only affects `multiple`. |
| `searchable` | boolean | `false` | Enables client-side filtering. |
| `search_mode` | string | `"inline"` | `inline` edits the trigger combobox; `popup` keeps the selected state in the trigger and filters from a searchbox at the top of the popup. Only affects `searchable`. |
| `search_label` | string | `"Search options"` | Accessible name of the popup searchbox when `search_mode="popup"`. |
| `search_threshold` | integer | `0` | Minimum query length before filtering starts; below it the full list stays visible. |
| `clearable` | boolean | `false` | Renders the clear button when a value exists. |
| `disabled` | boolean | `false` | Disables the combobox and hidden inputs. |
| `required` | boolean | `false` | `aria-required`; server validation remains the source of truth. |
| `max_height` | integer | `nil` | Cap in pixels; the styled theme defaults it to `20rem`. |
| `placement` | string | `"bottom"` | `top`, `bottom`, `left`, `right`. |
| `align` | string | `"start"` | `start`, `center`, `end`. |
| `offset` | integer | `4` | Gap in pixels. |
| `form` | string | `nil` | Forwarded to the hidden inputs for selects outside their form. |
| `on_change` | string | `nil` | Optional server event pushed with `%{id, value, values}`. |
| `on_search` | string | `nil` | Server event pushed with `%{id, query, values}` after debounced input; disables client filtering. |
| `search_debounce` | integer | `300` | Delay before pushing `on_search`. |
| `loading` | boolean | `false` | Server-owned loading state; hides options and shows the loading row. |
| `loading_message` | string | `"Loading options"` | Default loading text. |
| `rest` | global | — | Root HTML/LiveView attributes plus `class`. |

### Planned attributes (not v1)

- `creatable`, `create_label`, `create_event` for free-text autocomplete.
- Grouping via an optional `group` key on each option.
- Pagination/load-more events for async option lists.

Design the root attributes for these now (`data-creatable`), but do not declare
or document them until they work.

### Slots

- `:option` (`:let={option}`) — replaces the inner content of every option. The
  base still renders the `<div role="option">`, id, `aria-selected`,
  `aria-disabled`, and pointer selection. The slot data is a map:
  `%{value, label, description, disabled, keywords, selected, index, id}`.
  Keep the slot content non-interactive (icons, avatars, text): options are not
  focusable, and nested controls would break the combobox focus model.
- `:tag` (`:let={option}`) — replaces the inner content of each tag when
  `display="tags"`. The base keeps the tag wrapper, `data-value`, and remove
  button. The hook clones the slot content for values selected after mount, so
  keep it presentational; avoid interactive nodes, LiveView bindings, and
  duplicate ids. Server renders one inert `<template>` per option to support
  that cloning.
- `:header` — content above the listbox, inside the popup, separated from the
  options by a divider. Use it for context or bulk actions.
- `:footer` — content below the listbox, inside the popup, separated from the
  options by a divider. The header and footer stay outside the listbox role and
  do not scroll with the options.
- `:empty` — content shown when the list has no visible options.
- `:loading_indicator` — replaces the default loading spinner and message. The
  base keeps the status wrapper, `hidden` state, and `loading` toggle.
- `:toggle` — replaces the visible control. The base keeps the combobox input,
  focus, ARIA, keyboard, popup, and hidden form inputs; the slot owns the
  control chrome. It renders once per option plus a placeholder item, each
  wrapped in `[data-part="toggle_label_item"]` with `data-value` and
  `data-selected`; only the selected item is displayed, and the hook moves
  `data-selected` on selection without a round-trip. Each item receives the
  option's `label`, `value`, `description`, `keywords`, `selected`, and
  `option_disabled`, plus the field-level `values`, `selected_options`,
  `placeholder`, `multiple`, `disabled`, `clear`, and `indicator`. The control
  drops `data-field-control` and gains `data-custom-toggle`; the input stays in
  the trigger as a visually hidden focus target. The default clear button and
  indicator are not rendered, so the slot can render `toggle.clear` and
  `toggle.indicator` when it wants them. Inline search needs the visible input,
  so the slot requires `search_mode="popup"` when `searchable`.

The slot is named `:toggle`, not `:trigger`, because it replaces the public
toggle control. `trigger` remains the internal part that holds the combobox
input; a `:trigger` slot would imply only that inner row and would still leave
the control chrome outside the slot.

### Options contract

`options` is a list of maps or keyword lists. `value` is required; `label`
defaults to `to_string(value)`. All values are compared and submitted as
strings, matching native form behavior.

```elixir
[
  %{value: "pt", label: "Portugal", keywords: ["lisbon", "lisboa"]},
  %{value: "us", label: "United States", description: "Americas"},
  %{value: "aq", label: "Antarctica", description: "South Pole", disabled: true}
]
```

- `description` renders a second line, is linked with `aria-describedby`, and participates in filtering.
- `keywords` participates in filtering but is not rendered.
- Unknown keys are ignored.
- A selected value that is no longer present in `options` still shows its raw
  value (and stays selected). This is required for paginated, filtered, or
  server-loaded option lists.
- Grouping is deferred. Add `group` later without breaking existing options.

Do not accept `{label, value}` tuples alongside maps: keyword lists and tuples
are ambiguous, and metadata is central to the component.

## Anatomy

DOM order and `data-part` names:

```text
root                     [data-element="select"][data-part="root"]
  label                  [data-part="label"]
    label_text           [data-part="label_text"]
  control                [data-part="control"][data-field-control]
    trigger              [data-part="trigger"]
      chips              [data-part="chips"]        (multiple + display="tags")
        chip             [data-part="chip"]
          chip_remove    [data-part="chip_remove"]  (native button)
        chip_overflow    [data-part="chip_overflow"][role="status"]
          chip_overflow_count [data-part="chip_overflow_count"]
      search             [data-part="search"]       (native input role="combobox")
    clear                [data-part="clear"]        (native button)
    indicator            [data-part="indicator"]    (decorative chevron)
  content                [data-part="content"][popover="manual"]
    search_header        [data-part="search_header"] (search_mode="popup")
      popup_search_icon  [data-part="popup_search_icon"] (decorative)
      popup_search       [data-part="popup_search"][role="searchbox"]
    header               [data-part="header"]        (:header slot)
    separator            [data-part="separator"][role="separator"]
    listbox              [data-part="listbox"][role="listbox"]
      option             [data-part="option"][role="option"]
        option_label     [data-part="option_label"]
        option_description [data-part="option_description"]
        option_indicator [data-part="option_indicator"]
    loading              [data-part="loading"][role="status"]
    empty                [data-part="empty"][role="status"]
    separator            [data-part="separator"][role="separator"]
    footer               [data-part="footer"]        (:footer slot)
  hint                   [data-part="hint"]
  error                  [data-part="error"]
    error_icon           [data-part="error_icon"]
  hidden inputs          (no part; `data-select-value`)
```

Notes:

- The `control` element carries `data-field-control` and the field primitive's
  border, fill, height, padding, radius, disabled, invalid, and hover state.
- The trigger `search` input is always present. It is `readonly` when
  `!searchable` or `search_mode="popup"`; typeahead still works from its
  `keydown` handler. In popup mode it remains the trigger's focusable display
  and combobox, while the popup searchbox owns filtering.
- The `trigger` wrapper contains the tags and the search input; clicking it
  focuses the input and opens. Clear and tag-remove clicks stop propagation.
  Clear sits before the chevron so the chevron stays at the trailing edge when
  the clear button toggles.
- With `display="tags"`, the control aligns its actions to the first tag row so
  wrapped tags grow below the chevron instead of pushing it down. The first tag
  row fills the control's border-box height, so adding the first tag does not
  shift the layout.
- `content` is a manual popover in the top layer so overflow and z-index cannot
  clip it. It uses the elevation primitive.
- `content` is hidden by the popover until the hook opens it, so no-JS leaves
  the popup closed. That is acceptable; the native select is the no-JS path.

### Root data hooks

```text
id, phx-hook="FlintUI.Select", data-element="select", data-part="root"
data-state="closed" | "open"
data-values="<JSON array of selected strings>"
data-on-search="search_countries" (server search)
data-search-debounce="300"
data-loading (present while loading)
data-empty-message="<message pattern>"
data-filled (present when at least one value is selected)
data-multiple, data-searchable, data-search-mode="inline" | "popup"
data-clearable, data-disabled
data-display="text" | "tags", data-tag-overflow="wrap" | "collapse"
data-invalid, data-required
data-placement, data-align, data-offset
```

`data-values` is the server-owned state the hook reconciles against. Hidden
inputs are the form-facing copy of the same state. The JSON is produced with
Elixir's built-in `JSON.encode!/1`, never a third-party encoder.

## Behavior

### State machine

- Closed: the input shows the selected label (single) or the placeholder
  (multiple), the selected text or tags are visible, content is hidden.
- Open: the listbox is positioned below/above the trigger, the active option is
  tracked with `aria-activedescendant`, and the input keeps focus.
- Searchable inline: opening clears the trigger input to the search query (and
  shows `search_placeholder`); closing without a selection restores the selected
  label. Focusing a closed searchable select selects the label text so typing
  replaces it instead of appending.
- Searchable popup: the trigger always shows the selected state. Opening keeps
  the trigger display and moves focus to the popup searchbox; typing filters
  from there. Closing clears the popup query and returns focus to the trigger.
  The popup searchbox owns `aria-activedescendant` while open.
- Single selection: choose option -> update value -> close -> focus the input.
- Multiple selection: choose option -> toggle value -> keep open -> clear the
  query (if searchable) so the next value can be typed.
- Clear: single clears and keeps focus; multiple clears every value. Do not open
  the popup as a side effect.
- Disabled: no focus, no open, hidden inputs are `disabled`.

### Filtering and typeahead

- Client-side filtering matches the normalized query against label, value,
  description, and keywords. Normalize by lowercasing and stripping diacritics (`NFD` +
  combining-mark removal), so `"sao"` matches `"São"`.
- `search_threshold` keeps every option visible below the minimum query length;
  filtering starts only once the trimmed query reaches it.
- Hide non-matching options with the native `hidden` attribute. Do not render a
  second filtered list.
- If the active option becomes hidden, move the active option to the first
  visible one (or clear `aria-activedescendant` when none are visible).
- Show `:empty`/`empty_message` when no visible options remain.
- Do not filter during IME composition; listen for `compositionstart` and
  `compositionend`.
- Non-searchable selects get native-select-like typeahead over option labels
  with a 500 ms buffer and wrap-around, reusing the dropdown hook's approach.
- Server-side filtering uses `on_search` and keeps the query in the hook across
  `updated()` and close/reopen. It must not locally hide options; the server's
  option list is authoritative. The hook debounces input, sends an empty query
  below `search_threshold`, and preserves focus/open state while options patch.
- While `loading` is set, the options are hidden and the loading row is shown;
  `aria-busy` marks the listbox. The empty message supports `%{query}` and both
  loading and empty use polite live regions.

### Pointer behavior

- `pointerdown` on the control focuses the input without selecting text.
- `pointerdown` on an option calls `preventDefault()` so the input keeps focus;
  `click` commits the selection. This avoids the blur-close race.
- Outside `pointerdown` closes without stealing focus from the clicked element.
- Active option follows pointer hover so keyboard and pointer share one
  highlighted row.

### Multiple selection requirements

- Tags are rebuilt by the hook from the single `values` array. Server renders
  the initial tags for SSR; the hook reconciles them on mount/update. With the
  default text display the same `values` array feeds the comma-separated input
  value.
- Tag order follows selection order.
- `tag_overflow="collapse"` measures rendered tags against the trigger width and
  hides the tags that do not fit behind a `+n` tag. The hidden tags remain
  selected; their remove buttons leave the tab order, and the overflow tag's
  accessible name lists the hidden labels. The hook recalculates after each chip
  render, on `ResizeObserver` changes, and after fonts load. The search input
  keeps `--_select-tag-search-min` (1.5rem) so it remains usable.
- Each tag's remove button is a native `<button type="button">` with an
  `aria-label` of `"<remove_label> <label>"`.
- `max` caps the number of selected values. At the cap, unselected options get
  `aria-disabled` and are skipped by pointer and keyboard until a value is
  removed; selected options stay available for deselection.
- `Backspace` in an empty search input removes the last tag in tag display mode.
- Removing an unknown value (one not in `options`) still works; the tag label is
  the raw value.
- Multiple values submit as repeated hidden inputs named `<name>[]`. Do not add
  an empty sentinel input; document that the server should use
  `params["tags"] || []` (unlike `checkbox_group`, a multi-select has no
  "unchecked" semantic).

## Accessibility

- The trigger `search` input is the combobox: `role="combobox"`,
  `aria-haspopup="listbox"`, `aria-expanded`, `aria-controls="<id>-listbox"`,
  `aria-autocomplete="list"` when inline-searchable, `aria-activedescendant`
  while open in inline mode, and `aria-required`/`aria-invalid` as needed.
- In popup mode the popup field is a `searchbox` named by `search_label`, linked
  to the same listbox with `aria-controls`, and owns `aria-activedescendant`
  while open. Focus returns to the trigger on close.
- The listbox is `role="listbox"` with `aria-labelledby` pointing at the label.
  Multiple adds `aria-multiselectable="true"`.
- Options are `role="option"` with stable ids, `aria-selected`, `aria-disabled`,
  and `aria-label` from the option label. If a description is rendered, link it
  with `aria-describedby`.
- Hint and errors are linked with `aria-describedby`; invalid uses
  `aria-invalid="true"`, never color alone.
- Do not move DOM focus into options. `aria-activedescendant` plus the input's
  retained focus is the pattern.
- Announce filtering changes through the active option, not a live region in v1.
  Add a visually hidden `role="status"` later only if user testing shows a gap.
- Decorative chevron/check icons are `aria-hidden="true"`.

### Keyboard (v1)

- `Enter` / `Space` on a closed non-searchable select open the list.
- `ArrowDown` / `ArrowUp` open and move the active option (wrapping), or move it
  while open. Disabled and hidden options are skipped.
- `Home` / `End` move to the first/last visible option.
- `Enter` selects the active option. Single closes; multiple stays open.
- `Space` selects/toggles the active option only on a non-searchable select; on
  a searchable select it types a space.
- `Escape` closes, restores the search input to the selected label, and keeps
  focus on the input.
- `Tab` / `Shift+Tab` close without preventing focus movement.
- Printable characters on a non-searchable select run label typeahead.
- `Backspace` removes the last tag in an empty tag display search input.

## Form integration and LiveView

### Hidden inputs

Single:

```html
<input type="hidden" name="user[country]" value="pt" data-select-value />
```

Multiple:

```html
<input type="hidden" name="user[tags][]" value="elixir" data-select-value />
<input type="hidden" name="user[tags][]" value="rust" data-select-value />
```

- No `name` means no hidden inputs; the select still works visually but does not
  submit.
- `disabled` adds `disabled` to every hidden input.
- `form` is forwarded to every hidden input.
- `field` derives the name and value. `multiple` appends `[]` when missing.
- Use `Phoenix.HTML.Form.normalize_value("select", value)` and `List.wrap` for
  multiple values.

### How the hook notifies LiveView

The hook's `values` array is the local state. On every commit it:

1. Rebuilds the hidden inputs (single: one; multiple: one per value).
2. Dispatches `input` and `change` on the **search input**, which is always
   present and form-associated, so removing a hidden input never removes the
   event target. A form-level `phx-change` sees the updated serialized form.
3. Dispatches `fl:select:change` on the root with
   `%{value: value_or_nil, values: values}`.
4. Pushes `on_change` when configured.

Document that `phx-change` belongs on the enclosing `<form>`, not on
`<.select>`. Use `on_change` for standalone selects that are not inside a
form; do not combine a form-level `phx-change` with `on_change` unless the
handler is idempotent, because both will fire on every selection.

### Server round-trip

- On mount, remember the server's `data-values`. On `updated()`, compare the new
  `data-values` with the previous server value, not with the local selection. If
  the server changed it, adopt it without dispatching another change; otherwise
  keep the optimistic local selection across unrelated patches.
- If the server normalizes or replaces a selection with a different value, the
  re-render changes `data-values` and the hook rebuilds tags and selected
  state.
- Preserve the current search query across `updated()` unless the server
  explicitly clears the value; do not reset the input on every option patch.
- Listen for the closest form's `reset` event and re-sync from the last server
  values on the next microtask, so a native form reset restores the
  server-rendered selection.

## JavaScript hook

New `assets/src/components/select.ts`, registered as `"FlintUI.Select"` in
`assets/src/hooks.ts`.

Shape:

- `class Select extends FlintHook`.
- Cached parts: root, input, trigger, control, chips, listbox, content, empty,
  clear, options.
- Config from root data: multiple, display, tag overflow, max, searchable, search
  mode, search threshold, clearable, placement, align, offset, max height.
- State: `open`, `values: string[]`, `query`, `activeId`, `typeahead`, option
  metadata, positioner, timers, `generation` for async close.
- `mounted()`: read config, reconcile `data-values`, bind listeners, start
  positioner lazily on first open.
- Mirror `data-state`, `data-filled`, and the content's `data-empty` on every
  local change so CSS can react without a server round-trip. `data-values`
  remains server-owned; the local `values` array is the live client state.
- `updated()`: refresh parts, re-read config, rebuild option metadata, reconcile
  server values, reapply selection/filter/active, reposition if open. Do not
  close an open popup just because options changed.
- `destroyed()`: stop positioner, clear timers, disconnect the tag overflow
  `ResizeObserver`, cancel its animation frame, remove document listeners.

Reuse `createPositioner` from `lib/position` and the dropdown's top-layer
open/close/animation pattern. Reuse `FlintHook` parts and `util` helpers. Do not
extract a shared overlay abstraction in this change; the duplication with
dropdown/popover is already accepted, and a refactor would widen the diff.

Set the content's minimum inline size to the control width (an internal
`--_fl-select-anchor-width` custom property) so the popup aligns with the
trigger. Recompute it on open and on positioner updates.

## Styled layer

The base declares the usual internal `:flint_parts` connector plus a
`:root_attrs` connector (like `FlintUI.Base.Input`) so the styled wrapper can add
`data-select`, `data-field`, `data-size`, and `data-radius` without putting those
hooks on the caller's global attributes.

New entry `FlintUI.Styled.Select` with:

- `base: FlintUI.Base.Select`
- `css: "styled/select.css"`
- `primitives: [:field]`
- `tokens: [:color, :radius, :font, :spacing, :control, :field, :duration, :ease, :elevation]`
- Props: `size` (`xs`..`xl`, default `md`) and `radius` (`none`..`xl`, default
  `md`), both owned by the `:field` primitive. Numeric `size` is not meaningful
  for this component; keep it a scale.
- One public var in v1: `--fl-select-max-height` (default `20rem`). The
  `max_height` attribute writes it in pixels on the listbox.
- Wrapper template forwards `class`, `rest`, `:option`, `:tag`, `:header`,
  `:footer`, and `:empty`; it adds `data-select`, `data-field`, `data-size`, and
  `data-radius` to the root via `root_attrs`, like the input wrapper.

Theme CSS (`priv/templates/styled/select.css`):

- Root layout; `control` chrome comes from `field.css`.
- Trigger layout, tags, search input reset, indicator rotation in the open
  state, clear button, option rows (hover/active/selected/disabled/description),
  check indicator, header/footer dividers, empty state, content elevation and
  max height. In tag mode, a filled control uses the block inset as its inline
  start padding so the first tag lines up with the vertical gap. An empty list
  hides the listbox so its padding does not push the empty message below the
  popup's center. Collapse mode keeps the trigger and chips on one row, reserves
  `--_select-tag-search-min` for the input, and styles the `+n` tag alongside a
  regular chip. Popup search mode styles a borderless search row with a leading
  icon and a divider at the top of the popup; the active option, not the input,
  carries the visual focus cue. A filled tag trigger gives that display input
  zero width.
- Use the shared field fill/border/placeholder inputs and `color-mix` for the
  active/selected fills; no component-level radius var.
- Add the select's focused control to `priv/templates/focus.css`:

  ```css
  [data-element="select"][data-select]
      > [data-part="control"][data-field-control]:has(
          [data-part="search"]:focus-visible
      ) {
      border-color: var(--fl-focus-border-color, revert-layer);
      outline: var(--fl-focus-ring-width) var(--fl-focus-ring-style)
          color-mix(
              in oklab,
              var(--fl-focus-ring-color) var(--fl-focus-ring-alpha),
              transparent
          );
      outline-offset: var(--fl-focus-ring-offset);
  }
  ```

- Keep component CSS to anatomy only. Size and radius selectors already exist in
  `field.css`, so the theme contract can resolve them through the `:field`
  primitive.

## Files to add or change

Add:

- `lib/flint_ui/base/select.ex`
- `lib/flint_ui/styled/select.ex`
- `priv/templates/styled/select.ex.eex`
- `priv/templates/styled/select.css`
- `assets/src/components/select.ts`
- `assets/src/components/select.test.ts`
- `test/base/select_test.exs`
- `test/styled/select_test.exs`
- `docs/lib/flint_ui_docs_web/docs/select.ex`

Change:

- `lib/flint_ui.ex` — register `{:select, [:open_select, :close_select, :toggle_select]}`
  and add `select` to the moduledoc list.
- `lib/flint_ui/styled.ex` — register `FlintUI.Styled.Select`.
- `assets/src/hooks.ts` — register `"FlintUI.Select"`.
- `priv/templates/focus.css` — focused control selector.
- `docs/lib/flint_ui_docs_web/docs.ex` — map `select: Select`.
- `docs/lib/flint_ui_docs_web/components.ex` — regenerate the docs wrapper
  (`mix flint.add select` / `mix flint.update --force` in `docs/`).
- `lib/flint_ui/generator.ex` — bump `wrapper_api/0` only if the shared wrapper
  contract changes. A new component with no new seam calls does not require a
  bump, but confirm against `test/generator/seam_test.exs`.

## Tests

Base (`test/base/select_test.exs`):

- Default render: root element/hook/state, combobox role, listbox role, option
  roles and labels, placeholder, hidden input.
- `field` integration: id/name/value/errors, `used_input?`, `aria-describedby`,
  `aria-invalid`, multiple `[]` name.
- `multiple`: hidden inputs per value, `aria-multiselectable`, tags and remove
  buttons, no sentinel.
- `searchable`: inline vs popup search, `aria-autocomplete`, search
  placeholder, popup search label and focus return.
- Disabled/required: root data hooks, disabled input/hidden inputs,
  `aria-required`.
- `:option` slot replaces inner content while keeping roles/ARIA.
- `:tag` slot replaces tag content; inert templates support client-side cloning.
- `tag_overflow="collapse"` shows `+n` and exposes the hidden labels in its
  accessible name.
- `:header` and `:footer` slots render around the listbox with separators.
- `:empty` slot and `empty_message`.
- Unknown selected value still renders selected/raw label.
- `max_height` inline var, placement/align/offset data.
- Generated ids are stable per render; derived ids for combobox/listbox/options.

Styled (`test/styled/select_test.exs`):

- Adds `data-select`, `data-field`, `data-size`, `data-radius`.
- Forwards base attrs, `class`, `rest`.
- Forwards `:option`, `:tag`, `:header`, `:footer`, and `:empty`.
- `max_height` maps to the listbox style.
- Generated wrapper declares all base attrs/slots.

JS (`assets/src/components/select.test.ts`):

- Open/close via click, keyboard, outside pointerdown, Escape, Tab.
- Active descendant movement, wrapping, disabled/hidden skipping, Home/End.
- Typeahead on non-searchable; filtering on searchable (accents, keywords,
  composition).
- Single selection updates hidden input, closes, returns focus.
- Multiple toggles values/hidden inputs and stays open.
- Clear and tag removal.
- Change events on the form signal input and `fl:select:change`.
- `updated()` reconciles server values and preserves query/open state.
- Form reset re-sync.
- Disabled no-ops.

Theme/generator:

- `mix test test/theme/contract_test.exs` and `test/generator/seam_test.exs`.
- Full `mix format && mix compile --warnings-as-errors && mix test` before
  finishing.

## Docs

New `FlintUIDocsWeb.Docs.Select` page:

- **Styled**: basic single; searchable; multiple + clearable; custom option slot;
  sizes; disabled options; field/error integration. Previews use `fl-*`
  utilities, not Tailwind classes.
- **Base**: why this exists next to `input type="select"`; options contract;
  form/hidden-input contract; a11y; keyboard; JS requirement.
- **CSS**: parts, `data-select`/`data-field` hooks, `--fl-select-max-height`,
  states, and the `:field` primitive relationship.
- Add the page to the docs sidebar/catalog through `docs.ex` and regenerate the
  docs wrapper.

Docs prose should be direct about trade-offs: native select for no-JS and
platform UI; this component for filtering, tags, and custom option content.

## Milestones

1. **API sign-off** — confirm name, data-driven options, v1 scope, and the
   readonly-input combobox approach.
2. **Base + JS, single mode** — server markup, hidden input, open/close, active
   descendant, selection, focus, tests.
3. **Search + multiple + clear** — filtering, tags, typeahead, Backspace,
   change events, tests.
4. **Styled layer + theme + docs** — wrapper, CSS, focus, docs page, examples.
5. **Server search** — `on_search`, debounce, loading row, async/start_async
   contract, query interpolation, tests and docs.
6. **Deferred** — groups, creatable autocomplete, pagination, virtualization.

## Risks and open questions

- **Two sources of truth.** `data-values`, hidden inputs, tags, and local
  `values` can drift. Keep one `values` array in the hook and make hidden
  inputs/tags pure projections; reconcile only in `updated()`.
- **LiveView patches while open.** Options can be renumbered or replaced. Refresh
  parts and option ids in `updated()`; never assume cached option nodes survive.
- **Readonly input semantics.** A readonly input with `role="combobox"` is a
  pragmatic single-focus solution. Verify with VoiceOver/NVDA; if it is
  announced poorly, fall back to a `button role="combobox"` for the
  non-searchable/single case while keeping the same parts contract.
- **Localization.** `empty_message`, `clear_label`, and `remove_label` are
  explicit strings with English defaults. If more UI strings appear, replace
  them with a single `messages` map rather than adding one attr per string.
- **Search + server filtering.** `on_search` owns the query and option list
  while the popup is open. Preserve the query across close/reopen so the server
  results and input stay in sync; flush a pending debounce before closing.
- **Async response ordering.** The component trusts the server to ignore stale
  results. Document the `search_query` guard and keep `loading` false only when
  the latest query is rendered.
- **Groups and creatable options.** Both are desirable but affect keyboard,
  filtering, and form serialization. Keep them out of v1 so the core select is
  solid.

## Settled decisions

1. **Name:** `select`. No `combobox` alias.
2. **Options API:** data-driven `options` plus the `:option` render slot. No
   compound `select_option` family.
3. **Scope:** v1 is the local select; v2 adds server search through `on_search`
   with `search_debounce` and `loading`. Creatable, groups, pagination, and
   virtualization stay deferred.
4. **Multiple submission:** match the native `<select multiple>` contract used by
   `FlintUI.input type="select"`. When a multiple field has no selection the
   browser submits no parameter, so the server uses `params["tags"] || []`.
   Likewise this component renders one hidden input per selected value and no
   empty sentinel.

   The `checkbox_group` sentinel exists because an unchecked checkbox would
   otherwise disappear from the params entirely, including when the group is
   submitted with other fields. A multiple select has the same "nothing selected"
   meaning natively and needs no sentinel. Do not add one here just to make the
   two components' markup look alike; consistency is with the native control,
   not with the checkbox group.
