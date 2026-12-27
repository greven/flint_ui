# Shell playground: prove the shell compositions

## Status

Proposed — not started. Written after the shell restructure (header and main
share the content column, rails run full height, `container` pairing aligns by
construction) so a future session can build the playground against the new
topology. Delete this note once the playground ships and is documented, per
AGENTS.md.

## Goal

A Mantine AppShell-style playground (reference: https://alpha.mantine.dev/app-shell/)
where a controls drawer selects shell variations and the preview composes them
live. Three jobs:

1. **Prove the design** — the restructured shell should compose into many
   distinct looks with props alone. Every look that needs custom CSS is a gap
   to record or fix.
2. **Surface gaps** — missing props, awkward variable plumbing, undocumented
   composition patterns (see hypotheses below).
3. **Produce copy-pasteable HEEx** — the current configuration rendered as a
   snippet, so the playground doubles as a composition reference.

Candidate for the eventual Pro package, but build it first in the docs app to
prove the design. `themes_live.ex` (`/themes`) is the in-repo reference for
composition, URL state, and control patterns.

## Context

- The shell restructure landed: header + main share the content column beside
  full-height rails; `container` on shell + header aligns at every breakpoint
  by construction; `--fl-shell-offset` defaults to `0px`; `inset="body"` panels
  the header too; new `column` part.
- Docs dogfooding rule (design/documentation.md Phase 5): compose with
  components and `fl-*` utilities only. The docs `app.css` custom block is
  commented out with a TODO — the playground must not add custom CSS either.
- A full-width bar spanning over the rails is composed by rendering it above
  the shell and omitting the `:header` slot (documented in the shell
  moduledoc). The playground should demo this look too.

## Variation matrix

The playground must compose every row of this matrix with props alone:

| Dimension        | Values                                                                 |
| ---------------- | ---------------------------------------------------------------------- |
| `layout`         | `page` \| `app`                                                        |
| Measure          | fluid (default) \| bleed (`container` on shell + header) \| restrained (`inset="body"` \| `"main"`) |
| Rails            | none \| sidebar start \| sidebar end \| aside \| sidebar + aside (both positions) |
| Rail sizes       | `sidebar_size` / `aside_size`: `sm` `md` `lg`, numeric, breakpoint map  |
| `gap`            | `none` `sm` `md` `lg`                                                  |
| Surfaces         | `surface`, `sidebar_surface`, `aside_surface` (solid/soft/strong/transparent per prop) |
| `dividers`/`outline` | on \| off                                                           |
| `collapse`       | `always` `sm` `md` `lg` `xl` `2xl` `never`                             |
| Chrome           | banner on/off, header slot on/off, external bar above shell, footer on/off, sticky header |
| Content          | `page_header` + `page_content` demo content; narrow-width preview to show the drawer |

Named presets (buttons that set a whole config) should cover at least:
**Docs** (page, sidebar start, bleed, sticky header), **Dashboard** (app,
sidebar + aside, fluid), **Marketing** (no rails, external bar, restrained
main), **Inbox** (app, sidebar end, collapse always).

## UI sketch

- Route: `/themes` lives top-level; propose `/playground/shell` or `/shell` —
  decide with nav placement (open question below).
- Full-viewport preview area + settings drawer on the end side (same pattern
  as the themes settings drawer, `data-drawer-toggle`), with preset buttons
  above the controls.
- Controls composed from the catalog: `select`, `checkbox`, `field_group`,
  `button`, segmented options where they fit. Record any control that is
  missing or awkward — that is a catalog gap.
- Live HEEx snippet of the current config with a copy button (dogfood
  `copy_button`).
- URL state: query params encode the config for sharing (themes uses
  `?preset=`); `phx:shell-*` localStorage keys for persistence, mirroring the
  themes editor's `phx:*` keys.

## Technical approach

1. **Composition function first** — a pure module mapping a config map to shell
   props (and to the external-bar composition when the header slot is off).
   This mapping is the real deliverable: if a matrix row cannot be expressed,
   the gap is visible here before any UI exists. Unit-test the matrix.
2. **LiveView** (`ShellPlaygroundLive`) rendering the preview from the config
   assign; controls write back into the config.
3. **URL state + presets + snippet panel**, reusing the themes editor's
   patterns (`ThemePreview.from_preset`-style parsing, share base).
4. **Tests**: config → `data-*` hooks on the shell root (LiveViewTest),
   preset application, URL round-trip. No brittle HTML assertions.

## Gap hypotheses to verify

- External full-width bar composition (above the shell) — needs a documented
  pattern; maybe a wrapper is warranted.
- Sticky `page_header` under a sticky site header (`--fl-page-header-offset`)
  — is the plumbing ergonomic?
- `app` layout below the collapse breakpoint (body scrolls, main overflow
  visible) — verify it behaves.
- Mobile drawer toggle placement (header `:leading` slot) across presets.
- Missing props: sticky banner? footer `container` pairing? header `measure`
  consumption now that the shell no longer reads `--fl-header-measured-height`?

## Non-goals

- Pro packaging, pricing, or licensing decisions.
- Replacing or restyling the component reference pages.
- Any custom CSS in the playground itself (dogfooding rule).

## Open questions

- Route name and nav placement (top-level like `/themes`, or under Components?).
- Final preset list and their names.
- Snippet flavors: styled only, or styled + base toggle (component pages
  already have a layer toggle to reuse)?
- Share URL format: full config in query params vs preset id + overrides.

## Sequence for the implementing session

1. Composition function + preset matrix as a pure module, with tests.
2. LiveView shell: preview + drawer controls driven by the config.
3. URL state, presets, snippet panel with copy.
4. Walk the full matrix at narrow and wide widths; record every gap in
   `design/pending.md` or fix it directly, then delete this note.
