# AGENTS.md

Repository guidance for FlintUI. **NEVER append session logs, progress notes, or new sections to this file.** Only add a rule if a test or compiler cannot enforce it; put component details in `@moduledoc` or `docs/` instead.

## Commands (`mix` requires `mise exec --`)

- Single test (default during dev): `mise exec -- mix test test/path/to_test.exs --max-failures 1`
- Full check (only before finishing): `mise exec -- mix format && mise exec -- mix compile --warnings-as-errors && mise exec -- mix test`
- Assets (`priv/static/` is gitignored; required before Hex build): `mise exec -- mix assets.build`
- Docs (run when `docs/` or templates change): `cd docs && mise exec -- mix precommit` (the docs compile writes its theme copy from the library automatically)
- Custom hue: `mise exec -- mix flint.palette brand --from "#8b5cf6"`

## Core Rules

- **Pre-release:** No deprecation shims or compatibility layers. Change APIs directly and update all internal consumers, registry entries, templates, and docs in the same commit.
- **No accidental deps:** Use Elixir's built-in `JSON` (never `Jason`), standard library, and optional Tailwind. Floating UI is bundled in `priv/static/flint.js` and imported **only** in `assets/src/lib/position.ts`.
- **Tool preference:** Prefer Tidewave MCP (`get_source_location`, `project_eval`, `get_docs`) over `grep` and shell exploration when the docs server is running.
- **Comments:** Keep them terse and only where the code is not self-explanatory; no long rationale blocks.

## Architecture & Sources of Truth

- **Base (`lib/flint_ui/base/<name>.ex`):** Implements `FlintUI.Component` (`meta/0`, `build_attrs/1`, `render/1`, plus `keyboard/0`, `events/0`, `css_vars/0` as needed). `parts_attrs/0` and `states/0` are generated from the `@flint_schema` declaration (`:parts` in DOM order, root first; `:states` deriving selectors from the declared attributes) — never hand-write them. Attribute and slot declarations go through `schema_attrs :name, attrs: [...], slots: [...]` calls placed immediately before each component function's first `def` clause — never hand-write `attr`/`slot` blocks; a `:global` attr auto-declares `flint_parts`, and `__before_compile__` fails on any mismatch. `build_attrs/1` stays hand-written, guarded against the declaration by `FlintUI.PartsContract`. `lib/flint_ui/base.ex` compiles the public functions into `FlintUI.Base` (`use FlintUI.Base` imports them; `FlintUI.Base.button/1` fully qualified).
- **Behavior (`use FlintUI.Behavior` in the base component):** The client/server contract, declared once — hook name, commands, events, server callbacks. The component derives its `commands/0`/`events/0` metadata, typed command helpers, `hook_name/0`, and `data-on-*` attrs from it; `FlintUI.Base` derives its aux helper lists; `mix flint.gen.contracts` renders `assets/src/contracts.gen.ts`, which the JS hooks import or are checked against (`assets/src/contracts.test.ts`). Keyboard prose stays a hand-written `keyboard/0`. Complex helpers opt out with `generate: false` + `helper:`.
- **DOM & Focus:** `data-element` on root only; `data-part` on parts (nested FlintUI components keep `data-element`). `parts_attrs/0` is strictly in DOM order. Add bordered interactive controls' focused root to `priv/templates/focus.css` using `var(--fl-focus-border-color, revert-layer)`.
- **Styled (`FlintUI.Styled`, compiled from `lib/flint_ui/registry/<name>.ex` entries + `priv/templates/styled/<name>.{ex.eex,css}`):** The registry entry and its EEx template are the single source of truth; `FlintUI.Styled.API` compiles each entry into a component function in `FlintUI.Styled` at compile time (`use FlintUI` imports them; it expects the caller to already have `use Phoenix.Component`). Templates are tracked with `@external_resource`, so editing one recompiles `FlintUI.Styled`. Styled components call only base components (`FlintUI.Base.*`) and the public helpers `FlintUI.Styled.Color`, `.Size`, `.ContainerSize` — treat those as public API since ejected copies call them too. `mix flint.add <name>` ejects a markerless copy into the user's app; there is no refresh task.
- **Primitives & Tokens (`priv/templates/`):** Controls opt into `data-control` (`primitives/control.css`); fields opt into `data-field` + `data-field-control` (`primitives/field.css`). Component CSS lives in `@layer components`, keeps anatomy only, has selectors for every non-default prop, and **never** defines `--fl-<component>-radius` or exceeds 6 `--fl-<name>-*` vars (`--_fl-*` is JS-internal). Utilities live in `FlintUI.Utilities` (`fl-` prefix, `@layer utilities`), never in `Generator.part_paths/0`.
- **Color & Surface Tokens:** `color` accepts semantic roles (`primary`, `secondary`, `info`, `success`, `warning`, `danger`), `neutral` (inverted black/white), `inherit`, or the 18 palette hues (`palettes/*.css`). Text tiers (`text`, `text-highlighted`, `text-toned`, `text-muted`, `text-dimmed`—never use `dimmed` for readable text) derive from `--fl-text-base`. Chrome ladder (`background`, `surface`, `surface-raised`, `surface-subtle` 3%, `surface-strong` 6%, `border-subtle` 7%, `border` 10%, `border-strong` 18%) derives from `--fl-surface-base`. Neutral surface controls, including fields, share the `--fl-color-border-control` edge; `--fl-color-neutral-soft-border` aliases it.
- **Design notes (`design/`):** Check before touching covered areas (e.g., `design/pending.md`); delete note once shipped and documented.

## Testing Contract (Keep Lean & Non-Flaky)

- **No brittle HTML/CSS assertions:** Never assert exact class strings, whitespace, inline style order, or generated hash strings. Assert semantic DOM (`data-element`, `data-part`, `data-*` state hooks, ARIA attributes) via `LazyHTML` / `Floki` or `Phoenix.LiveViewTest.render_component/2`.
- **No design assertions:** A page's looks are not a contract. Never assert which `variant`/`color`/`size`/`radius`/`pill`/`side` a control uses or which decorative utilities it carries — those change freely with the design and make tests brittle. Page tests assert behavior and structure only: state -> `data-*` hooks, events, ARIA, navigation targets. Exception: prop -> `data-*` mappings are the contract in component tests and in prop-editing features (the component-page playgrounds, the themes editor) — assert those.
- **Core behavior only:** Write 1 focused test file per component (`test/base/<name>_test.exs`, `test/styled/<name>_test.exs`). Test default render, key prop -> `data-*` mappings, slot rendering, and ARIA/keyboard attributes. Base tests use `use FlintUI.Base`; styled tests render the real compiled components via `FlintUI.StyledCase` (`use FlintUI`); use `compile_generated!/3` only for compile-time config (defaults) tests. Do not test CSS cascade. Every base test file also runs the two `FlintUI.PartsContract` checks (`test/support/parts_contract.ex`): every rendered part attribute is declared in `@flint_schema`, and every declared state selector matches the DOM in the scenarios that exercise it. `mix flint.gen` scaffolds both; keep them green by fixing the schema, never by weakening the assertions.
- **Targeted runs:** Always run the single changed test file during iteration; run full `mix test` only once at the end.

## Docs (`docs/AGENTS.md` + `docs/lib/flint_ui_docs_web/docs/<name>.ex`)

- Implement `FlintUIDocsWeb.Docs.Page` (`base_docs/0`, `sections/0`, `render_section/1`, `parts_demo/1` using `@parts_id`). Start pages with `<DocsComponents.page_header ...>`; use `<Markdown.prose>` or `class="docs-link"` (never bare `underline`).
- **Previews & snippets use `fl-*` utilities, never Tailwind classes** (`h-64`, `p-4`, `text-sm`, `border-default`, …). Copied examples must not depend on the docs app's Tailwind build; use the layout primitives (`fl-stack`, `fl-cluster`, `fl-grid`) and atomics, and a `style` only for a value no utility covers (such as a fixed `block-size`).
- **CoreComponents parity:** When shipping a `CoreComponents` replacement (`flash`, `table`, `list`), delete it from `docs/lib/flint_ui_docs_web/components/core_components.ex` and migrate all usages in the same change.
