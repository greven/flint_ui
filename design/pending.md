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

## Shell playground findings (shipped)

The shell playground (`/playground/shell`, `FlintUIDocs.ShellPlayground` +
`ShellPlaygroundLive`) shipped with every row of the variation matrix
expressible with props alone — no custom CSS was needed. Verified working:
the external full-width bar (rendered above the shell with the `:header` slot
omitted) needs no wrapper; the `container` shell+header pairing aligns by
construction; rail sizes accept presets, pixel numbers, and CSS lengths; the
sticky in-slot header composes as slot-wrapper utilities plus `sticky={false}`
on the header, as the registry documents.

Decisions on the note's open questions: route is top-level
`/playground/shell` linked next to Themes; presets are Docs, Dashboard,
Marketing, Inbox; the snippet is styled-only; the share URL encodes
`?preset=<id>` on an exact preset match and the full field params otherwise.

Remaining gaps, not fixed:

1. **Collapse breakpoints are viewport media queries.** A narrow preview pane
   cannot demonstrate the sidebar drawer — the collapse rules are
   `@media (max-width: …)` on the viewport, so only resizing the browser
   window triggers the drawer. Either the shell adopts container queries or
   playground-style demos document window resizing as the demo path.
2. **Bounding `layout="app"` in an embedded pane is consumer knowledge.** It
   works via `fl-flex-1 fl-min-h-0` on the shell root inside a definite-height
   flex column, but the registry doc only says "give it a bounded height".
   Document the exact recipe in the shell docs.
3. **The mobile drawer toggle's visibility class is derived by hand.**
   Consumers map `collapse` to `lg:fl-hidden` & friends themselves (the
   playground does it in `ShellPlayground.toggle_class/1`). A documented
   pattern or a convenience would remove the derivation.
4. **`Layouts.app` double-stickies the docs header.** The registry tells
   in-slot headers to stay static (`sticky={false}`) while the slot wrapper
   carries the sticky utilities; `Layouts.app` puts the utilities on the slot
   but leaves the header's own `sticky` at its `true` default. Fix by passing
   `sticky={false}` to the slotted `site_header` (verify visually first).
5. **Not yet verified visually:** `app` layout below the collapse breakpoint
   (body scrolls, main overflow visible) and a sticky `page_header` under a
   sticky site header (`--fl-page-header-offset`). The server-rendered hooks
   are tested; a human browser pass at narrow widths is still owed.
6. **Mini-rail icon-only rendering is the rail content's job.**
   `sidebar_collapsed` (with the `toggle_shell_sidebar/2` command helpers)
   narrows the sidebar to `--fl-shell-sidebar-collapsed-size` and exposes
   `data-sidebar-collapsed` on the root, but hiding labels is up to the rail
   content. A `navlist` collapsed mode — or a documented CSS pattern keyed off
   the root hook — is the follow-up so consumers get icon rails without hand
   rolling selectors.

## Split top bar (validated, structural follow-up open)

The popular split top bar — a sidebar header cell sharing one row height with
the internal main header, divider running through — was validated in the
playground with option A (fixed shared height). The preview header runs at one
fixed row height in **every** configuration (shell root and external bar
alike), so toggling the **Split bar** switch in the Header section never
resizes the bar; the switch spawns the `:sidebar_header` cell and moves the
demo brand into the rail cell. Browser-verified: both cells render at the same
y and height, adjacent.

The continuous bottom hairline needed care: the header root's 1px border lives
*outside* its bar part while the cell is border-box (border inside), so a
naive `fl-border-b` jogs the line 1px at the rail edge. The shell now gives
every pinned rail header a `min-block-size` of
`calc(var(--fl-header-height, 3.125rem) + 1px)` — the +1 because the cell's
hairline sits inside its box while the bar's sits outside — so the cell's
bottom edge reaches the bar root's bottom edge and the lines coincide; taller
content pushes past the bar. The demo sets `--fl-header-height: 3.5rem` (bar
56px, root 57px) and the cell carries only border utilities — a color class
that follows the header surface (`fl-border-default`/`-subtle`/`-strong`),
cleared with the Outline switch via `fl-border-b-0` — with no fixed height.
Both hairlines land on the same pixel row, verified by measurement and
screenshot.

Option A's limits, visible in the demo: the min-height matches the bar only
while neither side's content pushes past it, and the cell inherits the drawer
panel's padding rather than the header gutter. The structural follow-up
(option C) is a shared body-grid row with the drawer panel subgridded so
`:sidebar_header` lands in the header row — same height by construction,
content-driven. Decide after presets whether the look earns a first-class
shell feature (opt-in attr, symmetric `:aside_header`).
