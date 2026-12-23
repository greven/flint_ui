# Pending design notes

Notes for work that is deliberately postponed. Delete a note once it ships and
is documented (see AGENTS.md).

## Theming-contract audit (postponed)

**Question this answers:** does the move to package-shipped CSS mean components
no longer have `data-*` attributes? **No.** The `data-*` hooks stay exactly as
they are — they are the styling contract (`flint.css` targets them) and the
override escape hatch (app CSS can target them after the import). Nothing about
the audit removes or renames them.

**What the audit is:** with the theme CSS now shipping inside the package
instead of being copied into the app, users customize via (a) `--fl-*` custom
properties and (b) their own rules targeting `data-*` hooks. Path (b) always
works, but it means writing selectors against internal hooks. The audit would
make path (a) sufficient for common customizations by expanding the public
variable surface, so users rarely need to touch `data-*` selectors at all.

**Proposed scope (pilot first):**

1. Pick representative components (button, input, card, modal) and audit their
   `priv/templates/styled/*.css` + primitives for visual decisions that are
   currently only reachable via `data-*` selectors (e.g. a variant's shadow
   strength, a border style, a spacing step).
2. For each gap, either expose a `--fl-<component>-*` variable (respecting the
   AGENTS.md cap of 5 per component — revisit the cap if the audit shows it is
   too tight for package-shipped CSS) or document the intended `data-*`
   override as the supported path.
3. Write down the override contract in the docs: load order (`@import` first,
   overrides after), `@layer` behavior (unlayered app CSS beats layered theme
   CSS), and which knobs are vars vs selectors.
4. Only then decide whether to roll the audit out to all ~94 components.

**Why postponed:** it is a multi-session design task across the whole catalog,
and the current escape hatch (data-* rules after the import) already covers
every customization, so nothing is blocked on it.

## Component-count audit (part 3, audited 2026-12-23, partially shipped)

**Question this answers:** which of the 94 base components are pure anatomy
that could collapse into a parent, and which earn their module? Every
`lib/flint_ui/base/*.ex` was classified by declared attrs, slots, `phx-hook`,
`keyboard/0`/`events/0`, and conditional link rendering (moduledocs stripped so
doc examples did not count as behavior).

**Why sub-components exist at all:** HEEx slots cannot nest, and named slots
cannot interleave with `inner_block` content. Repeated or interleaved anatomy
(items, separators between items, label+value pairs) therefore needs real
components — the same reason Radix/Ariakit/Base UI keep item and separator
components. Most sub-components also carry per-instance attrs or link
semantics, which slots cannot express either.

**Findings (94 modules):**

- **~73 keep — behavior, link semantics, form logic, or slot-rich anatomy.**
  Includes everything with a hook or keyboard/events (overlays, tabs, groups,
  form controls), the 6 conditional-link renderers (`badge`, `text`,
  `breadcrumbs_item`, `navbar_item`, `navbar_menu_item`, `navlist_item`), the
  formatters (`date`, `relative_time`, `number`, `flag`), and the slot-rich
  composites (`card`, `empty`, `item`, `timeline_item`, `page_header`,
  `page_section`, `header`, `shell`, `heading`, `list`).
- **~18 leaf-shaped — single element, trivial attrs, `inner_block` only.**
  Generic primitives: `kbd`, `menu_mark`, `skeleton`, `cluster`, `stack`,
  `container`, `page_content`, `group`, `separator`. Family anatomy:
  `avatar_group`, `item_group`, `dropdown_group`, `breadcrumbs`, `navlist`,
  `data_list`, `data_list_item`, `dropdown_separator`, `timeline`.
- **3 genuine merge candidates** — anatomy that exists solely inside one parent
  and that slots CAN express without interleaving problems:
  `data_list_item_label` + `data_list_item_value` (→ `:label`/`:value` slots on
  `data_list_item`, which already owns the grouping `<div>` and orientation
  attrs) and `dropdown_header` (→ `:header` slot on `dropdown`, always rendered
  first). `dropdown_separator` is NOT a merge candidate: separators interleave
  with items, which named slots cannot express.

**Shipped (2026-12-23):** the data_list merge. `data_list_item_label` and
`data_list_item_value` are gone; `data_list_item` renders the `<dt>`/`<dd>`
itself from required `:label`/`:value` slots (each accepting a `class` attr),
with `label`/`value` parts declared in its `@flint_schema`. Base modules,
registry entries, styled templates, CSS (merged into `data_list_item.css`),
tests, and the docs (`themes_live.ex`) were updated in the same change. One
implementation note: this LiveView renders `class={nil}` as `class=""`, so the
item merges the caller's slot class into the part attribute map only when
present rather than passing `class={...}` directly.

**Options when picked up:**

1. **Leaf shorthand** — a `FlintUI.Component` declaration that generates the
   ~18 leaf modules (base module + registry entry + shared styled leaf
   template) from a one-liner. No public API change; preserves autocomplete
   discoverability and per-component docs pages. Attacks the real cost: a
   `<dt>` with two `data-*` attributes currently costs ~70-120 lines of base
   module plus a registry entry, an EEx template, a CSS file, and two test
   files.
2. **Targeted merges** — collapse the 3 merge candidates into parent slots.
   Changes the public API for those families; docs become family pages with
   parts sections (the `@flint_schema` `parts:` entries already carry doc
   strings, so generation supports this).
3. Both: shorthand for the generic primitives, merges for the family anatomy.

**Why postponed:** the data_list merge shipped; the remaining decision is
whether to do the `dropdown_header` merge and/or the leaf shorthand (option 1)
for the ~18 leaf-shaped modules. That is a public-API decision that needs the
maintainer.
