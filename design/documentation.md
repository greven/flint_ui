# Documentation architecture: one source, two renderers

## Status

Phases 1 through 4 are implemented. The Phase 3 Button pilot and
`/docs/components/button` are enabled, while other component routes remain
unpublished. Button has task-oriented tabs, a curated canonical outline, marked
examples, convention-based component enhancements, and metadata-driven controls.
Quickstart and Forms have convention-based guide enhancements, including live
validation with accessible errors. The Phase 5 dogfooding audit is recorded below;
the library-level prose wrapper pilot is complete on Button and Quickstart,
including light, dark, and narrow visual checks. Docs-only Lumis highlighting
covers static and dynamic code, while ExDoc remains independent. Code panels and
other restyling have not started. Phase 6 remains full rollout with per-component
API correction. The
previous implementation in `../flint_ui_arch` is a reference for extraction and
preview techniques, not a migration source.

## Problem

FlintUI currently has several documentation surfaces with different amounts of
accuracy and detail:

- `README.md` describes the packaged styled components and optional ejection.
- `guides/introduction.md` still describes the older generate-into-the-app model.
- The Phoenix docs app has a theme playground but no complete guided journey or
  component catalog in the current checkout.
- Base component `@moduledoc` files contain substantial component prose, while
  styled templates have their own shorter `@doc` text.
- `FlintUI.Docs` already extracts component moduledocs and metadata, but the
  current docs app does not use that extraction to render a catalog.
- A fresh `mix docs` build does not emit `guides/introduction.md` as a page and
  reports links intended for the docs app, such as `/components/checkbox`, as
  missing ExDoc references.

The goal is not to choose between ExDoc and the Phoenix app. The goal is to make
them two presentations of the same documentation model.

## Decision

Use **canonical source documents plus structured metadata, with renderer-specific
enhancements**:

1. **Task-oriented prose** lives in Markdown files under `guides/`.
2. **Component prose** lives in the base component's `@moduledoc`.
3. **Structured reference data** comes from `schema_attrs`, `@flint_schema`,
   `FlintUI.Behavior`, and `FlintUI.Registry` entries.
4. **Docs-app enhancements** live in separate optional modules. They add live
   previews, controls, interactive anatomy, and playground behavior; they do not
   become a second copy of the prose.
5. **ExDoc is a static renderer** of the same sources. Every enhanced block must
   have a useful static Markdown fallback.

In short:

```text
Canonical Markdown / @moduledoc ──> ExDoc static pages
                         └──────> Docs app Markdown renderer
Structured schemas / registry / behavior ──> both reference renderers
Docs-app enhancement modules ──────────────> Docs app only
```

## Source-of-truth boundaries

| Content                                                  | Canonical source                           | ExDoc                                              | Docs app                                    |
| -------------------------------------------------------- | ------------------------------------------ | -------------------------------------------------- | ------------------------------------------- |
| Getting started and task guides                          | `guides/*.md`                              | ExDoc extras                                       | Same files, rendered as routes              |
| Component overview, usage, accessibility, keyboard prose | `lib/flint_ui/base/<name>.ex` `@moduledoc` | Native module documentation                        | `FlintUI.Docs.Component` normalized prose   |
| Attributes and slots                                     | `schema_attrs` declarations                | Native function docs or generated reference output | Generated tables                            |
| Parts, states, and DOM hooks                             | `@flint_schema`                            | Generated reference output if needed               | Generated tables and interactive anatomy    |
| Commands, events, and server callbacks                   | `use FlintUI.Behavior`                     | Generated reference output if needed               | Generated tables and event inspectors       |
| Styled props, tokens, and relations                      | `FlintUI.Registry` entries                 | Generated reference output if needed               | Generated tables and playground controls    |
| Live demos and preview controls                          | Docs-app enhancement modules               | Not applicable; static example remains             | Optional enhancement of a canonical example |
| Navigation and route mapping                             | Shared guide/component manifest            | ExDoc extras/groups                                | Docs router and sidebar                     |

The styled template's `@doc` must not become a second full component guide. It
should be a short generated description of the styled wrapper's delta, with a
link to the canonical component documentation. The base moduledoc remains the
prose source; registry metadata describes the styled props.

## Why not the alternatives

- **Do not scrape generated ExDoc HTML.** It couples the app to ExDoc's markup,
  loses source structure, and makes live enhancements difficult.
- **Do not maintain a second Markdown tree under `docs/`.** That recreates the
  current drift in a different directory.
- **Do not put HEEx or LiveView components in `@moduledoc`.** ExDoc cannot render
  them and the library would acquire a dependency on the docs app.
- **Do not make the old per-component page modules the canonical source.** Their
  `render_section/1` clauses are useful enhancement examples, but copying their
  prose would preserve the outdated architecture and setup instructions.
- **Do not require hand-written per-component docs pages.** A generic or
  generated page must cover the whole catalog on day one.

## Shared guide pipeline

### Canonical files and manifest

Keep guide prose in `guides/`. Add a small shared manifest for guide ID, title,
source path, navigation group, and order. The manifest contains navigation
metadata, not duplicate prose. Both ExDoc's `extras`/`groups_for_extras` and the
docs app's router/sidebar consume it.

Add explicit root ExDoc configuration in `mix.exs`; do not rely on the current
default output to discover guides. The configuration should include the README,
the guide manifest's Markdown files, and the desired guide groups.

### Docs-app loading

The docs app reads the same files, with `@external_resource` declarations so
editing a guide triggers recompilation. MDEx is already a docs-app dependency;
the root library should not acquire an MDEx dependency just for documentation.

A docs-app source adapter should:

1. Load a guide by its manifest ID.
2. Parse its Markdown into headings, prose, links, and code blocks.
3. Preserve stable section anchors and example IDs.
4. Render ordinary blocks as Markdown.
5. Replace or wrap an enhanced block only when an enhancement is registered.
6. Fall back to the ordinary static block when no enhancement exists.

The app should support generic guide routes and use the same manifest for
navigation. Initially, `/` and `/getting-started` redirect to Introduction;
Quickstart renders at its own route with a live example rather than maintaining
separate home-page prose.

### Portable enhancement markers

Enhancements need stable identities that do not depend on code-block order.
Use a portable marker attached to a normal fenced code block, for example an
HTML comment immediately before the fence:

````markdown
<!-- flint:example id="email-basic" -->

```heex
<.input field={@form[:email]} type="email" label="Email" />
```
````

The fence is the canonical example and remains visible in ExDoc. The docs-app
parser uses the marker to find an enhancement such as:

```elixir
%{
  guide: "forms",
  example: "email-basic",
  preview: FlintUIDocsWeb.Examples.EmailField,
  controls: [:variant, :size]
}
```

The enhancement module supplies the live component and control schema. It must
not supply a second explanation of the field or a second copy of the example.

**Decision: hidden in rendered HTML only.** The current-checkout probe showed:

- ExDoc's Earmark adapter produces a comment node. Normal HTML rendering preserves
  it as an HTML comment, so it is not visible as page text but remains in
  view-source. `skip_comments: true` removes it; EPUB rendering already uses that
  option.
- ExDoc's Markdown formatter writes the original source, so the marker can appear
  in `.md` and other source-derived outputs.
- MDEx parses the marker as an HTML block. Safe rendering (`unsafe: false`)
  emits `<!-- raw HTML omitted -->`; unsafe rendering preserves the comment. The
  docs app must extract enhancement metadata from the source/AST before
  sanitization and must not enable unsafe HTML globally.

Direct shared Markdown is therefore acceptable under this policy; a shared
compiler is not required. Re-run the compatibility probe when ExDoc or MDEx is
upgraded. If the policy later changes to **strip markers everywhere**, introduce a
shared source compiler that removes markers from ExDoc outputs while the docs app
continues to read the same canonical source. Generated output would be a build
artifact, not a second authoring source.

## Docs-app information architecture

The initial navigation is deliberately small: **three Getting Started pages and
three Guides**. Components and Themes are separate top-level destinations.

| Section         | Page          | Route                                           | Purpose                                                                                |
| --------------- | ------------- | ----------------------------------------------- | -------------------------------------------------------------------------------------- |
| Getting Started | Introduction  | `/docs/getting-started/introduction`            | What FlintUI provides, styled versus headless, and when to use each layer.             |
| Getting Started | Installation  | `/docs/getting-started/installation`            | Hex/npm dependencies, setup, CoreComponents/flash migration, and verification.         |
| Getting Started | Quickstart    | `/docs/getting-started/quickstart`              | The first styled render and the first real LiveView interaction.                       |
| Guides          | Theming       | `/docs/guides/theming`                          | Tokens, palettes, light/dark behavior, and a link to the theme playground.             |
| Guides          | Forms         | `/docs/guides/forms`                            | Fields, labels, validation, errors, uploads, and form-focused LiveView patterns.       |
| Guides          | Customization | `/docs/guides/customization`                    | Tokens → `data-*` hooks → ejection → headless components, plus ownership and upgrades. |
| Components      | Catalog       | `/docs/components` and `/docs/components/:name` | Generated component reference, not a hand-written guide.                               |
| Playground      | Themes        | `/themes`                                       | The existing interactive theme editor, linked from Theming.                            |

The third Getting Started page is named **Quickstart**, rather than the broader
**Usage**, so it has a focused outcome. Installation contains the migration step
initially; it can become a standalone guide when that material grows.

All documentation pages live under `/docs/*`. `/`, `/docs`, and
`/docs/getting-started` redirect to Introduction. No legacy URL redirects or
compatibility routes are retained. This avoids a separate home-page prose
source. A custom landing page can be added later without changing the canonical
guides.

Keep the canonical source files flat initially; the manifest supplies navigation
groups and routes, so the URL hierarchy does not require a parallel directory
hierarchy:

```text
guides/
  introduction.md
  installation.md
  quickstart.md
  theming.md
  forms.md
  customization.md
```

Later candidates include Core concepts, LiveView patterns, Overlays and
navigation, Data display, Icons and utilities, and a standalone Migration guide.
Do not publish empty routes for these pages; add them to the manifest when their
canonical content is ready.

## Shared component pipeline

### Canonical component document

Reuse and extend the existing `FlintUI.Docs` extraction rather than creating a
new parser in the docs app. The current implementation already provides:

- `description/1` and `doc_sections/1` for intro and `##` sections;
- attribute, slot, part, state, event, keyboard, command, and CSS-variable
  readers;
- registry-aware part selectors and relations.

A normalized component document should combine:

```text
%{
  id: :button,
  title: ...,
  summary: ...,
  prose: %{intro: ..., sections: [...]},
  base_api: ...,
  styled_api: ...,
  parts: ...,
  states: ...,
  commands: ...,
  events: ...,
  keyboard: ...,
  relations: ...
}
```

The docs app renders this document generically. ExDoc continues to render the
base module's native documentation. If identical reference tables are required
in ExDoc, generate them from the same normalized document at build time; never
hand-write a parallel table.

### Generic page with optional enhancements

Every enabled component gets a useful default page with three task-oriented
tabs:

- **Docs** contains the canonical intro, curated Usage, advanced Examples,
  Accessibility, Keyboard, and relations. Usage groups essential tasks rather
  than devoting a section to every prop.
- **API** combines styled props, forwarded base attrs, and all slots in one
  consumer view. A **Base only** switch shows the exact headless attrs, slots,
  and requiredness. Commands and events also live here.
- **CSS** contains parts, DOM and property hooks, state selectors, CSS variables,
  tokens, and primitives.

Tab and layer state is deep-linkable, and only the active panel renders. Enable
components explicitly during rollout; disabled component routes stay
unpublished. An optional enhancement registry can add, for example:

- a live button variant playground;
- an input validation demo;
- a modal focus demo;
- an interactive parts/anatomy highlighter;
- a select server-search demo;
- links into the existing theme playground.

Enhancements are keyed by component ID and canonical example ID. An unknown key
is a CI error. A missing enhancement is not an error and never removes the static
documentation.

#### Enhancement module convention

Registration follows component module names rather than a central n×m list:

```text
docs/lib/flint_ui_docs_web/enhancement/components.ex
docs/lib/flint_ui_docs_web/enhancement/components/button.ex
docs/lib/flint_ui_docs_web/enhancement/controls.ex
```

The facade in `enhancement/components.ex` derives
`FlintUIDocsWeb.Enhancement.Components.Button` from the normalized component ID
and loads it on demand. `FlintUIDocsWeb.Enhancement.Controls` owns metadata-derived
control rendering and coercion. Mix already compiles the files, so do not maintain
a wildcard-generated registry that can become stale. Never derive atoms from raw
route input.

The component module declares and implements its examples in the same file:

```elixir
defmodule FlintUIDocsWeb.Enhancement.Components.Button do
  use FlintUIDocsWeb, :html
  use FlintUIDocsWeb.Enhancement.Components, component: :button

  example "button-basic", :basic,
    controls: [:variant, :color, :size]

  example "button-pending-save", :pending_save
  example "button-slots-and-triggers", :slots_and_triggers,
    controls: [:trigger],
    initial: %{trigger: true}

  def init(:basic), do: %{}
  def init(:pending_save), do: %{loading: false}

  # render/2 and optional handle_event/4 clauses
end
```

The `example` declarations generate `component/0` and `examples/0`. The module
callbacks are:

- `init(key)` — pure custom state for one example; control props are resolved
  from API defaults plus `initial`, then merged with this state;
- `render(key, assigns)` — the example demo;
- `handle_event(key, action, params, state)` — optional custom interactions;
- `code(key, props)` — optional dynamic snippet for an interactive example.

The parent LiveView owns state by canonical example ID, preserves it across tab
patches, and resets it on remount. Validation covers naming agreement, unique
example IDs and local keys, canonical marker existence, default init/render, and
module contracts. Keep each component's examples in one file; do not add
per-example subfolders or nested example modules.

#### Guide enhancement convention

Guides use a parallel convention, without controls or dynamic snippets:

```text
docs/lib/flint_ui_docs_web/enhancement/guides.ex
docs/lib/flint_ui_docs_web/enhancement/guides/quickstart.ex
docs/lib/flint_ui_docs_web/enhancement/guides/forms.ex
```

`FlintUIDocsWeb.Enhancement.Guides` derives each module from the manifest guide
ID. Modules declare `examples/0` and implement `init/1`, `render/2`, and
`handle_event/4`. `GuideLive` owns state by canonical example ID, preserves it
while patching the same guide, and resets it when the guide changes. Validation
checks module naming, unique canonical IDs, and default init/render callbacks.
The static fence always remains beside the demo. Quickstart demonstrates event
state; Forms demonstrates field-used validation, accessible errors, and submit
outcomes using `Phoenix.Component.to_form/2`, with no Ecto dependency.

#### Playground controls

Control schema comes from the normalized component document. Each example only
selects controls and supplies example-specific initial props; it does not repeat
attribute values, defaults, types, or documentation.

- Values derive select options, booleans derive checkboxes, and scalar types
  derive text or number inputs. Labels come from attribute names unless
  overridden. `allow_custom` and `multi` use composite controls as special cases.
- API defaults used for snippet omission and reset are distinct from example
  initial props. Initial props must reproduce the canonical example.
- A generic control event validates the selected key, coerces its value using
  metadata, updates props, and rerenders the demo and snippet. Standard attrs do
  not need custom event handlers; custom behavior still uses `handle_event`.
- Interactive examples may implement one `code(key, props)` callback. Do not
  start with a HEEx parse/modify/format round-trip. Test that the default snippet
  matches the canonical fence after normalizing formatting.
- Control selection and initial props stay in the docs-app enhancement module,
  not in canonical markers or moduledocs.

The old `flint_ui_arch` preview, snippet, source-toggle, and parts-demo techniques
can be reused selectively after they are adapted to the current `FlintUI.Registry`
and `FlintUI.Base` APIs. Their page-specific prose and old installation sections
should be discarded.

## Links and anchors

Shared sources need a portable link policy. Raw docs-app paths such as
`/docs/components/checkbox` are not portable ExDoc links.

Use source-oriented links in canonical content:

- guide-to-guide links use the shared guide ID or source-relative Markdown path;
- component references use a stable component ID or an ExDoc-autolinked module
  reference;
- section links use stable, explicit slugs;
- external URLs remain absolute.

A shared link resolver maps those references to the appropriate ExDoc URL and
docs-app route. Renderer-specific URLs may be generated by the resolver, but are
not authored independently in two places. Migration must rewrite existing
moduledoc links and make `mix docs --warnings-as-errors` pass for the shared
sources.

Anchors must be stable across both renderers. Enhancement IDs and section IDs
should be strings or otherwise deliberately managed identifiers, not values
derived from changing prose or block position.

## Authoring rules

1. **Keep documentation short, concise, and clear.** Write for scanning: lead
   with the user's goal or outcome, use descriptive headings, short sentences,
   and short paragraphs, and cover one idea per section. Put the essential step
   or example first, remove repetition, and move exhaustive detail into
   generated reference tables or linked sections rather than expanding prose.
2. Write explanatory prose once, in the canonical Markdown or base moduledoc.
3. Keep examples as ordinary fenced code blocks with stable IDs.
4. Add a docs-app enhancement only when interaction improves understanding.
5. Keep the static example useful without JavaScript and without the docs app.
6. Generate API tables from declarations, never from copied documentation.
7. Use `fl-*` utilities in copyable examples, following `docs/AGENTS.md`; do not
   make copied examples depend on the docs app's Tailwind build.
8. Treat setup commands and ownership instructions as canonical guide content,
   and keep task notices linked to the same sections.
9. Do not add substantial prose to an enhancement module. Move it to the source
   document so ExDoc receives it too.

## Related design constraint

The postponed theming-contract audit in `design/pending.md` remains relevant.
The customization guide should document the currently supported token and
`data-*` override paths without promising that every visual decision is already
available as a token. Revisit that guide when the audit ships; do not delete or
close the pending note as part of this documentation design.

## Implementation phases

### Phase 1 — Establish the canonical guides

- Inventory the current README, guide, moduledoc, styled `@doc`, and task-notice
  content; mark what is current and what is obsolete.
- Choose the first canonical journey: install, first styled render, first
  LiveView interaction, customization, and ownership.
- Add the shared guide manifest and explicit ExDoc `docs` configuration.
- Rewrite `guides/introduction.md` and add the initial flat guide files from
  scratch: `installation.md`, `quickstart.md`, `theming.md`, `forms.md`, and
  `customization.md`. Include the actual CoreComponents/flash migration step
  currently performed by the integration test, or update setup and document the
  new behavior.
- Add portable link resolution and make the ExDoc build emit the guides without
  shared-source warnings.

**Exit condition:** `mix docs` contains the quickstart and guides, and each guide
has a stable ID, route mapping, and working links.

### Phase 2 — Render the same guides in the docs app

- Add the docs-app source loader and MDEx renderer.
- Add generic guide routes and manifest-driven navigation for the decided
  three-plus-three structure.
- Keep every documentation page under `/docs/*`, with only the intentional
  entry-index redirects. Do not add legacy compatibility routes. Render
  Quickstart at its own route with one live example.
- Add tests proving that a guide edit changes both the ExDoc input and the
  docs-app output, and that section anchors match.

**Exit condition:** a guide has one authored file and two working presentations,
with no docs-app prose copy.

### Phase 3 — Generate the component catalog

- Build a normalized component document from `FlintUI.Docs`, schemas, behavior,
  and registry entries.
- Add generic component routes and a default page, with an explicit enabled list
  during rollout. The Button pilot publishes only `/docs/components/button`;
  relations to disabled components render as plain text.
- Generate API, parts, states, commands, events, keyboard, and relations sections.
- Add contract tests for missing docs, invalid relations, unavailable docs
  chunks, and metadata/reader mismatches.
- Resolve the styled-template `@doc` duplication in favor of the canonical base
  prose plus generated styled delta.

**Pilot status:** the normalized document validates base identity, prose,
relations, compiled styled attrs/slots, behavior names, and part order. Button
has a generic catalog/detail page and generated reference tables; its styled
`@doc` is the base summary plus registry delta and canonical link. Full rollout
remains gated on reviewing this pilot and checking a behavior-heavy component.

**Pilot exit condition:** Button has a complete default page without a
hand-written custom docs module, the generic pipeline validates its current
declarations, and every other component route remains unpublished.

### Phase 4 — Add enhancements incrementally

- Pilot the Docs/API/CSS structure with Button: curated canonical Usage and
  Examples, a unified consumer API with a Base only switch, and separate CSS
  references. The first Button pass deliberately excludes the playground.
- Use the verified hidden-in-HTML marker policy and extract metadata before MDEx
  sanitization; do not enable unsafe HTML globally.
- Use convention-based component modules and metadata-derived controls for
  Button playgrounds, with snippet parity tests and preserved static fallbacks.
- Pilot with `button` and one task-oriented guide. Use `input`, `modal`, and
  `select` as complexity cases without publishing their component routes before
  Phase 6.
- Reuse suitable preview/anatomy/source-toggle ideas from `flint_ui_arch`, but
  write fresh examples against the current API.
- Test both the enhanced app route and the static ExDoc representation.

**Exit condition:** enhancements add interactivity without changing the canonical
prose, and every enhanced example has a valid static fallback.

**Pilot status:** `button-basic`, `button-actions-and-links`,
`button-pending-save`, and `button-slots-and-triggers` are enhanced. Icon-only,
Button Group, and Custom Color remain static because the basic playground
already covers their visual props. Quickstart and Forms satisfy the guide pilot;
no additional component routes are published.

### Phase 5 — Refine the documentation design

**Dogfooding rule:** use FlintUI components and `fl-*` utilities wherever they
fit. Custom CSS is allowed only for composition or a demonstrated component gap.
Every rule that remains must have a written justification; do not add library
APIs or dependencies just to make the docs easier to style.

#### Current audit

Most custom UI is a usage gap, not a missing component:

| Current docs UI                                          | Phase 5 direction                                                                                                                                      |
| -------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `layout="app"` and no sidebar opener below `lg`          | Use `layout="page"` for long-form docs and add a `button` with `data-drawer-toggle="docs-shell-sidebar"`. These are current usage defects.             |
| Custom sidebar links and group headings                  | Compose `navlist`, `navlist_group`, and `navlist_item`; derive breadcrumbs and active state from the existing manifest/registry data.                  |
| Custom page headers, section titles, and content measure | Use `page_header`, `page_content`, `page_section`, `heading`, `text`, and `container` with non-sticky/transparent props where appropriate.             |
| Hand-styled catalog cards                                | Use linked `card` with title/description slots, `badge` metadata, and grid utilities.                                                                  |
| Hand-styled Docs/API/CSS links                           | Use `tabs` with custom link triggers. Select the composed button variant from the server-active tab; no inline shadow or selected-state CSS is needed. |
| Native API toggle button                                 | Use `button` with `aria-pressed` and `cluster` for the toolbar.                                                                                        |
| Eleven raw reference tables plus wrappers                | Use `table` markup mode to preserve semantic rows and test hooks. It already owns horizontal overflow; use `kbd` and `badge` where they fit.           |
| Raw playground inputs, selects, and checkboxes           | Keep metadata resolution/coercion, but render through `input`, `select`, `checkbox`, `field_group`, and layout utilities.                              |
| Custom enhancement and code frames                       | Compose `card`, `collapsible`, `copy_button`, `tabs`, and `scroll_area` before adding any frame CSS.                                                   |
| Raw Markdown flow                                        | Treat as a real gap below; do not preserve the current prose CSS block by default.                                                                     |

`themes_live.ex` already dogfoods much of the catalog and is the reference for
composition. Its inline styles should be reviewed individually; fixed dimensions
and one-off grid placement are acceptable only when no prop or utility covers them.

#### Previous repo: lift, adapt, avoid

Previous repo `../flint_ui_arch/docs` used as refrence.

**Lift the patterns, not the implementations:**

- Shell-as-scaffold: page layout, header, sidebar, breadcrumbs, mobile navigation,
  and an on-this-page outline.
- Derived navigation chrome and grouped catalog cards with status metadata.
- Heading anchors and `data-toc` regions so the outline comes from rendered
  sections rather than a second structure.
- Preview anatomy: one composed demo/controls/code unit, code flavors, copy and
  collapse actions, and optional source display.
- Reference information design: required/runtime/source badges and concise
  default/value presentation, rendered through the current `table`.

**Adapt selectively:**

- Keep the current Docs/API/CSS information architecture and canonical prose;
  use the old custom-link tab technique only as a behavioral reference.
- Start with a small preview frame. Defer resize, fullscreen, inert links, source
  toggles, and interactive parts highlighting until a concrete example needs them.
- Derive navigation from the current manifest and registry, not the old manual
  `Nav.ex` tree. Evaluate `intersect` before writing scroll-spy behavior; it may
  still need a small docs-owned coordinator for one active TOC entry.

**Do not copy:**

- The old 1,046-line CSS/Tailwind theme mapping, raw reference tables, deep
  `[data-part]` selectors, breakpoint hacks, or inline tab overrides.
- The 1,088-line preview or 344-line code panel wholesale, especially inline
  colocated hooks at that volume.
- Per-component page modules, duplicated setup/prose, old examples, or the old
  information architecture.
- `MDEx.Raw` rendering plugins for links or highlighting. Preserve the current
  safe rendering and marker-extraction policy.

#### Confirmed gaps to expose

1. **Prose flow:** `heading` and `text` are per-element; nothing owns Markdown
   rhythm, lists, inline code, links, and blockquotes. The approved wrapper-first
   library pilot below addresses this gap before further docs styling.
2. **Code panels:** there is no code-block component. Docs-only Lumis
   highlighting is approved below; compose the panel chrome from existing
   primitives without adding another dependency.
3. **TOC/scrollspy:** no turnkey component exists. Compose `navlist` and
   `collapsible`; keep any active-heading coordinator in the docs app unless a
   reusable need emerges.
4. **Advanced previews:** resize separators, fullscreen focus/inert management,
   and anatomy highlighting have no current primitive. Basic previews are
   composition; file these as gaps only if Phase 5 actually needs them.

Custom tab selected styling is not a gap for these server-rendered link tabs:
the active variant can be selected from `@tab` through component props.

#### Approved prose pilot

Build a library-level `prose` component rather than moving `.docs-markdown` into
another docs stylesheet. The public shape is:

```heex
<.prose as="article" size="md" spacing="md">
  {raw(sanitized_html)}
</.prose>
```

The base component renders only the semantic wrapper. The styled layer adds
`data-prose`, reuses `data-typography` and its existing `size` prop, and adds
`spacing` for outer and nested rhythm. Initial values are `sm`, `md`, and `lg`.
Prose-specific variables are limited to line-height, outer flow, nested flow, and
anchor offset; colors, radii, surfaces, and focus reuse existing tokens.

Initial coverage is headings, paragraphs, nested lists, links, blockquotes, `hr`,
inline code, and `pre`/`code`. Nested FlintUI component subtrees are excluded,
and `data-prose-ignore` opts raw embedded UI out. Component exclusion must be
scoped below the prose root (`[data-prose] [data-element]:not([data-prose]) *`);
an unscoped ancestor selector also matches outer layout components such as
`shell` and disables every prose descendant rule. The Button screenshot caught
this cascade defect, which semantic DOM tests cannot detect. The component does
not parse or sanitize Markdown, generate IDs, or highlight syntax. Nuxt-style
node mapping is deferred until a concrete need appears; it would reuse existing
primitives rather than create a large parallel `prose_*` family.

Pilot the component on Button and Quickstart. Keep enhancement demos outside
prose, preserve heading IDs and escaped code, and leave canonical Markdown and
ExDoc output unchanged. Component details belong in its base `@moduledoc` and
registry entry; its docs route remains gated by the normal Phase 6 rollout.

#### Approved syntax highlighting

Use MDEx's server-side Lumis engine in the docs app for both static canonical
fences and dynamic enhancement fallbacks. ExDoc intentionally keeps its own
Makeup pipeline. MDEx is already a docs dependency; the separate `lumis` Elixir
package is unnecessary. Add only the `lumis_wasm_*` parsers for languages actually
used, currently HEEx, Elixir, Bash, and CSS, and configure `:mdex_native` before
it compiles.

`FlintUIDocs.MarkdownRenderer` owns the shared sanitizer and highlighting options.
Dynamic snippets enter as code-block nodes, never interpolated Markdown or
`MDEx.Raw`; `unsafe: false` and sanitization remain in force. Unknown languages become escaped
plaintext. Lumis's linked formatter emits token classes without imposing a
palette or background, and `docs/assets/css/syntax.css` maps the current groups
to FlintUI's light/dark-aware text tokens. Prose and future code panels retain
surface ownership. Parser loading happens on first use; add warming only if
production measurements justify it.

LiveViewTest's `TreeDOM` serialization drops whitespace between highlighted
inline spans even though the actual HTTP response and browser preserve it. Keep
exact source-fidelity tests at the renderer level, compare leaf token sequences
for LiveView updates, and use a real browser for integration checks.

#### Sequence and exit condition

1. Implement and test the base/styled `prose` component and its token-driven CSS.
2. Add docs-only Lumis highlighting for static and dynamic code before building
   code panels.
3. Pilot prose on Button and Quickstart, then fix the shell layout and mobile
   drawer opener and replace sidebar, page-header, catalog-card, and API-toggle
   custom UI.
4. Continue the Button page with link tabs, markup-mode tables, composed
   enhancement controls, and code frames while preserving semantic test hooks.
5. Review Button, a representative guide, the catalog, and Themes at narrow and
   wide sizes for keyboard, screen-reader semantics, focus, contrast, and
   reduced motion. Record any remaining gap instead of growing docs CSS.

**Exit condition:** those pages have an approved responsive design without
source-pipeline or route regressions, and every remaining custom rule is tied to
composition or a documented gap.

### Phase 6 — Roll out, correct, and govern

- Roll out the remaining guides and components in small batches; do not import
  the old catalog wholesale.
- Before enabling each component, audit and correct its canonical base
  `@moduledoc`, examples, accessibility and keyboard prose, and styled-template
  `@doc` against the current base API, styled API, registry, and behavior.
  Remove stale props and examples, keep the prose concise, and enable the route
  only after the normalized document validates and the page is reviewed.
- Do not add legacy redirects or compatibility routes; pre-release URL changes
  update all consumers directly.
- Remove obsolete docs modules and duplicated setup prose after route parity is
  verified.
- Update the root and docs `AGENTS.md` contributor guidance in the same change
  that introduces generic/generated pages; the current guidance still describes
  hand-written per-component `Docs.Page` modules.
- Add CI checks for ExDoc warnings, guide/component manifest integrity, valid
  enhancement IDs, working links, metadata coverage, and docs-app route rendering.
- Run the docs app's `mix precommit` and the root documentation/build checks after
  each batch.

**Exit condition:** every published guide and component reflects its current API,
every component has a generated default page, and all documentation checks pass.

## Acceptance criteria

- Editing one canonical guide or base moduledoc changes both presentations.
- Guides and component prose are concise and task-focused, with clear headings,
  short paragraphs, and examples before exhaustive explanation.
- No docs-app module contains a second copy of canonical explanatory prose.
- Every component has a generated default page, even with zero enhancements.
- Every enhancement references an existing canonical section/example ID.
- Every enhanced example remains understandable in ExDoc without the docs app.
- Guide and component links resolve in both renderers, with stable anchors.
- The initial navigation matches the decided three Getting Started pages plus
  three Guides, with Components and Themes separate.
- Enhancement markers are not visible as rendered page text; their possible
  presence in view-source and Markdown outputs is documented and accepted.
- The root library gains no documentation-only runtime dependency.
- The old `flint_ui_arch` pages are not treated as the new source of truth.

## Open spikes to settle before full rollout

1. Whether native ExDoc module pages are sufficient for component reference, or
   whether generated reference extras are needed for parity with the app.
2. How production docs-app URLs and HexDocs URLs should cross-link while keeping
   canonical source links renderer-neutral.
3. Whether docs chunks are guaranteed in every docs-app build; CI must fail
   clearly if `Code.fetch_docs/1` cannot retrieve them.

Marker compatibility is no longer an open design question under the decided
hidden-in-HTML policy, but it remains a compatibility check on ExDoc/MDEx
upgrades.
