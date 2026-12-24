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
