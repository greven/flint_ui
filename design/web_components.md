# FlintUI Elements: Web Components exploration

Status: proposed; no implementation yet. Working name **FlintUI Elements**.
First spike: `fl-dialog`. Lit vs plain `HTMLElement` is decided by that spike.
Keep this file until the first element ships, then move the settled contract to
`@moduledoc` / the docs page and delete it.

## Context

FlintUI is LiveView-first. A React port was considered and rejected: it would be
a second full component library, with duplicated markup and a second framework
commitment, and it only serves consumers who already chose React. The useful
boundary is not "another framework"; it is **client-owned UI**:

- offline / PWA islands,
- highly interactive screens,
- embedded widgets that must work without a LiveView connection.

Web Components are the smallest standard boundary for that. They do not require
the consumer to adopt a framework, and they can reuse the existing DOM contract,
CSS, and most of the JS behavior.

## Goals

- Provide a client-side runtime for **stateful** FlintUI components.
- Reuse the existing theme (`flint.css`), data/ARIA contract, and behavior.
- Keep LiveView as the primary renderer; current LiveView components do not change.
- Work in plain HTML/TypeScript, and therefore in any framework.
- Keep the element bundle independent of LiveView.

## Non-goals

- Replacing LiveView or moving existing pages to client rendering.
- React / Vue / Svelte component packages.
- Web Components for every component. Static components stay HTML + CSS.
- Shadow DOM by default.
- SSR, RSC, or Declarative Shadow DOM.
- Offline data sync, storage, conflict resolution, or auth.
- A universal renderer or code generator from HEEx.

## What we have

| Layer | Reusable for elements? | Notes |
| --- | --- | --- |
| DOM/ARIA contract | Yes | `data-element`, `data-part`, `data-state`, ARIA. The CSS is keyed to it. |
| CSS / theme | Yes | Data-attribute selectors, ~14.6k lines. No HEEx dependency. |
| JS behavior | Mostly | ~18 modules, ~16.7k lines. 7 modules push LiveView events; `ViewHook` coupling is thin. |
| Markup / props | No | 71 HEEx components, ~26k lines. Slots, form fields, generated ids, `JS` commands. |
| Docs / examples | No | HEEx-first. |

The important finding: **the expensive asset is the behavior, and the portable
asset is the contract + CSS.** The markup is the part that has to be written
again for the stateful subset. That is the accepted tax.

## Prior art

- **Flux UI** now has a separate React beta package
  ([installation](https://fluxui.dev/react/docs/installation)). The docs show a
  separate package, provider, and public API; whatever is shared under the hood,
  the React surface is a parallel implementation, not the Livewire component
  API. That is the "port" model, and it confirms that a second framework is a
  second implementation.
- **Ark UI / Zag.js** ([ark-ui.com](https://ark-ui.com),
  [zagjs.com](https://zagjs.com)) is the closest "one core" model: framework-
  agnostic state machines with React, Vue, Solid, and Svelte adapters. It shares
  behavior, not markup. This is the reference for the controller layer.
- **Radix Primitives** is React-only; Vue and Svelte use independent ports
  ([Reka UI](https://reka-ui.com), [Bits UI](https://bits-ui.com)). Even mature
  ecosystems duplicate rather than share the render layer.
- **shadcn/ui** is copy-paste source per ecosystem
  ([shadcn-vue](https://www.shadcn-vue.com)); it shares tokens and conventions,
  not a runtime.
- **Web Awesome / Shoelace** ([webawesome.com](https://webawesome.com)) is the
  web-components runtime model: one implementation, framework wrappers on top.

The pattern: tokens, CSS, and docs are shared; behavior is sometimes shared;
the render layer almost never is across a server-rendered and a client-rendered
framework.

## Decisions

1. **LiveView stays primary.** Elements are a companion runtime, not a parallel
   library.
2. **No React package.** React would duplicate the markup and behavior for one
   framework's users; Flux's React beta is already a separate implementation.
   Web Components are the smaller, framework-agnostic boundary.
3. **Client-owned DOM only.** If LiveView owns the DOM, use the existing
   `phx-hook`. If the client owns it, use the element. Do not mix ownership of
   the same subtree.
4. **Stateful components only.** Roughly the 17 registered hooks, not all 71
   components. A button, card, badge, or heading does not need an element.
5. **Light DOM.** No shadow DOM in v1. The theme uses `:root` tokens,
   `[data-theme]` on `<html>`, `@layer`, global `fl-*` utilities, and deep
   data-attribute selectors. Shadow DOM would require adopting the stylesheet
   into every root and would break consumer overrides.
6. **Share controllers, not markup.** Extract behavior behind a host adapter.
   The LiveView hook and the element use the same controller. Markup is still
   implemented twice for the stateful subset; that is the cost.
7. **Lit vs `HTMLElement` is a spike decision.** Working hypothesis: Lit for the
   element shell, lifecycle, reactive properties, and template; plain
   `HTMLElement` for components where imperative DOM control dominates. Start
   with `fl-dialog`.
8. **No slots in v1.** Native `<slot>` only works in shadow DOM. Light-DOM
   composition uses moved children, `data-slot` markers, or properties.
9. **No SSR in v1.** Islands are client-owned. If server rendering is needed
   later, render the same contract server-side and enhance it.
10. **Do not depend on PR #4137.** It is a useful interop reference, not an
    architecture. See below.
11. **Offline is the application's job.** Elements remove the server-rendering
    dependency, not the data problem.

## Architecture

### Layers

```text
controllers/            framework-agnostic DOM behavior
  ├─ LiveView adapter   ViewHook wrapper          → flint.js
  └─ Element adapter    Lit or HTMLElement        → flint-elements.js
        └─ shared flint.css + DOM contract
```

Rules:

- Controllers must not import `phoenix_live_view`.
- Controllers talk to a host interface: root/parts, `emit(event, detail)`,
  `request(event, payload)` for server events, and state setters.
- The LiveView host maps `request` to `pushEvent`; the element host dispatches a
  `CustomEvent`.
- Event names are adapter-owned. The LiveView adapter keeps `fl:modal:*`; the
  element adapter can expose `fl:dialog:*`. The controller emits semantic
  events and the adapters name them.
- One owner per attribute. Lit owns the static tree and public reactive props;
  controllers own transient state and ARIA on existing nodes. Do not let both
  write the same attribute.

### Package layout

```text
assets/src/
  controllers/          # shared, no LiveView import
    dialog.ts
  components/           # existing LiveView hooks, thin adapters
  elements/             # fl-dialog; Lit and vanilla spike
  index.ts              # current hooks bundle
  elements.ts           # element registration
```

`package.json` gets an `./elements` export. `flint-elements.js` and the shared
`flint.css` are built by esbuild. The element bundle must not pull in
`phoenix_live_view`; otherwise a PWA pays for the LiveView runtime.

### DOM contract

Reuse `data-element`, `data-part`, `data-state`, and the existing ARIA. The
public element is `fl-dialog`; internally it wraps a native
`<dialog data-element="modal" data-part="root">` so `flint.css` works unchanged.

Open question: rename the internal contract and events from `modal` to `dialog`
before v1? Pre-release allows it, but it touches base, styled, docs, tests, and
CSS. The spike keeps `data-element="modal"` internally and exposes `fl-dialog`
and `fl:dialog:*` externally.

### Content composition

Native `<slot>` only works in shadow DOM, so light-DOM composition needs an
explicit design:

- Element children are the body. Move them once into a stable body container.
- Title / description: public attributes or `data-slot` markers.
- Footer: a `data-slot="footer"` child or a property.
- Never use `innerHTML` round-trips; preserve nodes and event listeners.

This is the main API question for `fl-dialog`; settle it in the spike.

### Styling

- Import the existing `flint.css`; do not create a second theme.
- Add host rules to `flint.css` (for example `fl-dialog { display: contents; }`)
  rather than Lit `static styles`, which are adopted into the shadow root only.
- Theme through the existing `--fl-*` tokens and `data-theme`.
- If a future component genuinely needs encapsulation, adopt the stylesheet into
  its shadow root and accept the theming trade-off. Do not do it now.

### LiveView boundary

- A client-owned island is a `<fl-dialog>` host with `phx-update="ignore"`;
  LiveView must not patch its subtree.
- Server → element: attributes, properties, or `JS.dispatch`.
- Element → server: `fl:dialog:*` events through a small bridge hook that calls
  `pushEvent`.
- Do not put `phx-hook` on the same element that owns its subtree unless the
  lifecycle is explicitly coordinated. Prefer one owner.

### PR #4137 (`HookedWebComponent`)

The closed POC adds a ~50-line `HookedWebComponent(Base)` mixin that creates a
`ViewHook` in `connectedCallback` and exposes `this.hook` with `pushEvent`,
`pushEventTo`, `handleEvent`, and `js()`. It is a draft POC, closed unmerged;
the author notes it uses no private API, so it is copyable.
[PR #4137](https://github.com/phoenixframework/phoenix_live_view/pull/4137)

Use it as a reference for the interop seam, not as a foundation:

- LiveView already supports `phx-hook` on a custom element.
- The element's `connectedCallback` and LiveView's `mounted` / `destroyed` can
  both run. Double mount/teardown is the risk.
- It is unsupported; vendor the pattern if needed.
- It is not needed for v1 elements, which are client-owned.

## Lit vs `HTMLElement`

Evaluate both on the same `fl-dialog` behavior:

| Criterion | What to compare |
| --- | --- |
| Public API | Attributes/properties, reflection, defaults, TypeScript types |
| Fit with controllers | How much re-render fighting; who owns `data-state` / ARIA |
| Light DOM | Template works into light DOM; no shadow root, no slots |
| Bundle | Runtime size and build complexity |
| Testing | Vitest/jsdom for logic, Playwright for top layer/focus |
| Interop | Usable from plain HTML, LiveView, React 19, Vue, Svelte |
| Maintenance | Debuggability, ecosystem, long-term risk |

### Lit hypothesis

Lit is the default for the shell:

- Small, standards-based, TypeScript-first runtime.
- Reactive properties, `@state`, `@query`, lifecycle, readable templates.
- `ReactiveController` is a clean adapter for extracted controllers.

Lit caveats for this project:

- Use `createRenderRoot() { return this; }` to render into light DOM.
- `static styles` are not applied in light DOM. Put host rules in `flint.css`.
- `<slot>` does not work in light DOM. Use light-DOM composition.
- Prefer `static properties` + `customElements.define(...)` initially to avoid
  decorator toolchain risk with the existing esbuild setup.
- Controllers stay Lit-free. A thin `ReactiveController` adapter binds them to
  the element lifecycle.
- Lit must not re-render controller-managed parts. For imperative components,
  the template is static and the controller updates attributes and focus.

### `HTMLElement` hypothesis

A plain base class is simpler where the controller already owns the DOM:

- No runtime dependency.
- No template/re-render conflict.
- More boilerplate for property/attribute reflection and initial markup.

The modal is a good test: it is mostly a native `<dialog>` plus state, events,
focus, and scroll lock. If Lit adds more friction than value there, it may still
be right for `tabs` or `select`.

## `fl-dialog` spike

### Goal

Prove the architecture on a real overlay and decide Lit vs `HTMLElement` with
evidence. The dialog exercises native `<dialog>`, the top layer, focus
containment and restoration, scroll lock, backdrop dismissal, exit animation,
content composition, and events.

### Scope

- `<fl-dialog>` with `open`, `aria-label` (or `label`), `role`,
  `close-on-esc`, `close-on-backdrop`, `lock-scroll`, `show-close`.
- Native `<dialog>` + `showModal()`; browser focus containment and restoration.
- Scroll lock, backdrop click, ESC, close button, exit animation.
- Public methods `show()`, `close()`, `toggle()` and the `open` property.
- Events `fl:dialog:open`, `fl:dialog:close`, `fl:dialog:toggle`,
  `fl:dialog:change`.
- Body content from light-DOM children; title/description via attributes or
  `data-slot`; footer via `data-slot="footer"` (defer if it blocks the spike).
- Reuse `flint.css` and the existing modal anatomy, including the nested card
  and close button. The element emits the styled wrapper's presentational hooks
  (`data-modal` and the default size/placement/backdrop hooks) so the existing
  CSS applies; the visual props themselves can be deferred.
- No LiveView import in the element bundle.

### Out of scope

- Server events, multi-dialog stacking, nested dialogs, forms, SSR.
- The full modal slot API; only what the spike needs.
- Renaming the base `modal` component.

### Implementation steps

1. Extract the modal behavior from
   [modal.ts](../assets/src/components/modal.ts) into
   `assets/src/controllers/dialog.ts` with a `DialogHost` interface. Keep the
   existing `FlintUI.Modal` hook as a thin adapter so current behavior does not
   change.
2. Build `fl-dialog` in Lit: light DOM, internal native `<dialog>`, move children
   into the card body, generate ids for title/description, wire the controller.
3. Build the same component in plain `HTMLElement`, timeboxed, for comparison.
4. Tests:
   - Vitest/jsdom for state transitions, events, attribute reflection.
   - Playwright for top layer, focus containment/restoration, scroll lock,
     backdrop clicks, ESC, and animation.
5. Demo: a standalone HTML page with no LiveView, and an embedded LiveView page
   using `phx-update="ignore"` plus a bridge hook.
6. Record bundle size, code size, debugging friction, and the Lit vs vanilla
   decision.

### Acceptance criteria

- Visually equivalent to `FlintUI.modal` with the same `flint.css`.
- Opens and closes by property, method, ESC, backdrop, and close button.
- Focus enters the dialog on open and returns to the opener on close.
- Page scroll locks while open and releases on close.
- `fl:dialog:*` events fire with the expected payloads.
- No console errors; no `phoenix_live_view` in the element bundle.
- Works in current Chromium, Firefox, and Safari.

### Open questions

- Content API: attributes vs `data-slot` vs moved children.
- Public event names: `fl:dialog:*` vs keeping `fl:modal:*` for parity.
- Internal `data-element` name for the spike and before v1.
- Whether `fl-dialog` uses native `<dialog>` or the Popover API. Native
  `<dialog>` is preferred because it gives focus containment and inertness.
- Lit vs vanilla per component, not library-wide.
- Host display (`display: contents` vs `block`) and its effect on layout.
- Generated ids for `aria-labelledby` / `aria-describedby` when no `id` is set.

## Risks

- Two markup implementations for stateful components; drift over time.
- Lit re-renders and imperative controllers disagreeing about ownership.
- No slots: content composition may feel unidiomatic for web-component users.
- Lifecycle double-mount if an element is also used as a LiveView hook.
- jsdom cannot test the top layer, focus containment, or Floating UI; browser
  tests are mandatory.
- Bundle duplication of Floating UI and shared utilities; split per element
  later if needed.
- Naming churn (`modal` vs `dialog`) across base, styled, docs, and CSS.
- Scope creep: 17 elements is a second library if built all at once. Build only
  for real island use cases.
- Offline expectations: docs must say elements do not provide storage or sync.

## Phases

0. **Spike `fl-dialog`** in Lit and vanilla, with the extracted controller.
   Timebox: 1–2 weeks. Decide Lit vs `HTMLElement`.
1. **If green:** ship `fl-dialog`; add `fl-collapsible` and `fl-tabs` to prove
   the pattern beyond overlays.
2. **Package:** `flint-elements.js` + `flint.css`, `./elements` export, docs
   page, standalone and LiveView-island examples.
3. **Expand on demand:** add elements only for actual client-owned islands.
   Revisit shadow DOM, SSR, and form-associated elements if demand appears.

## References

- [PR #4137: HookedWebComponent](https://github.com/phoenixframework/phoenix_live_view/pull/4137)
- [Lit](https://lit.dev/)
- [MDN: Web Components](https://developer.mozilla.org/en-US/docs/Web/API/Web_components)
- [MDN: `<dialog>`](https://developer.mozilla.org/en-US/docs/Web/HTML/Element/dialog)
- Existing implementation: [modal.ex](../lib/flint_ui/base/modal.ex),
  [modal.ts](../assets/src/components/modal.ts),
  [modal.css](../priv/templates/styled/modal.css),
  [core.ts](../assets/src/lib/core.ts)
