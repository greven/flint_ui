# Pending implementations

Contributor reference for settled decisions not yet shipped (excluded from Hex). Once an entry ships, move its contract to `@moduledoc` and the docs page, then delete it here.

## Pending state for forms & status (`in progress`)

**Shipped (contracts now live in `FlintUI.Base.Button`, `FlintUI.Base.Toggle`, `flint.js`):**

- `loading` sets `aria-busy="true"`, `aria-disabled="true"`, `data-loading` (never native `disabled`), drops link destinations (`role="link"`, `tabindex="0"`), swaps submit buttons/toggles to `type="button"` + `data-pending-submit`, and blocks activation in `flint.js` capture-phase listeners.

**Settled decisions for remaining work:**

- **Server guard is mandatory:** Every pending event needs a guard clause (`def handle_event("save", _, %{assigns: %{saving: true}} = socket), do: {:noreply, socket}`).
- **Announcements:** Use a persistent `role="status"` (polite) region _outside_ the form/button and toggle its text (`"Saving…"`, `"Saved"`). Keep the control's accessible name stable; never rely on `aria-busy` alone to announce.
- **LiveView compatibility:** Never combine `phx-disable-with` with `loading` (it sets native `disabled` and replaces `textContent`). Note that `phx-submit` locks the form only until the server reply; `loading` covers async work after the reply.

**Deferred:**

- [ ] **Forms guide:** Document server guard, `phx-submit` vs. `phx-click`, external `role="status"` region, and focus-loss trade-offs.
- [ ] **`Status` live-region component** so users don't hand-write `role="status"`.
- [ ] **`Form`/`Field` pending contract:** How form-level `loading` composes with validation errors and submit guards.
- [ ] **In-flight client window:** Announce `phx-click-loading` / `phx-submit-loading` before the server reply (currently only server `@saving` is announced).
- [ ] **Focus restoration** after a non-navigating `phx-submit`.
- [ ] **Spinner semantics:** Decide if labelled `FlintUI.loading` should use `role="progressbar"` (enabling `aria-labelledby` spinner pattern) vs. `role="img"`.
- [ ] **Alias check:** Decide whether to add `data-pending` alongside `data-loading`.

**Open questions:**

- Should `<form>` carry `aria-busy` while pending (may defer updates inside the form; status region must stay outside)?
- Should the submit guard live in a `Form` component or stay a documented convention?

---

## Countdown and motion helpers (`deferred`)

**Settled decisions:**

- **`countdown` is paused.** A live ticking display is a client clock: the server renders the target, a hook drives the digits, and the server must never trust it for expiry. If it returns, scope it to fixed units (days/hours/minutes/seconds) from `until` or `duration`, server-render the first paint, expose `pause` as an attribute, show the final value under reduced motion, and reuse `Number`'s formatter.
- **No animation wrapper.** Motion is a styling concern, not a headless behavior. The reveal-on-scroll case is already a CSS transition gated on `Intersect`'s `data-intersected` hook; document that recipe and keep preset keyframes out of the bundle.

**Open questions:**

- Does a countdown belong in the base layer as a behavior, or in the styled layer as a recipe?

---

## Group and input groups (`deferred`)

**Settled decisions:**

- **Group stays child-agnostic:** `Group` (`role="group"`) targets direct children (`> *`) and exposes `--fl-control-*` size/radius tokens; it never takes on field anatomy (`<label for>`, `aria-describedby`, `aria-invalid`).
- **Compound input groups belong to `Input`/`Field`:** Prefix/unit addons, leading/trailing icons, clear/visibility buttons, and the shared outer border/focus ring live inside the field component.
- **Field sizing:** Field reuses `--fl-control-*` heights and adds inline padding in its own CSS.
- **Docs copy:** Say "any control" in Group docs rather than naming unshipped controls.

**Open questions:**

- How should a field root join an attached `Group` when the border is on the nested control rather than the wrapper (e.g., `display: contents` breaks the box holding label/hint/errors)?
- Should native `<input>` inherit Group `size`, or only `[data-element="input"]`?

---

## Pro templates and docs split (`deferred`)

**Settled decisions:**

- **Two repos, not one per artifact.** Keep the public `flint_ui` repo (library, public docs core, free docs app) and a private `flint_ui_pro` repo (Pro template HEEx/CSS, `mix flint.pro.add`, Pro docs app/auth/catalog). Modules and deployables are not repositories; split further only for a concrete release or access boundary.
- **No Pro source in the public repo.** The public repo must not contain Pro template markup or CSS. Hiding code behind a login inside a public app is not enough: the source would still ship in the repo and deployment.
- **The docs core stays public.** `flint_ui_docs` (layouts, preview card, code block, markdown/docs page, nav primitives, assets) contains no paid content. Only the Pro templates and the Pro docs app/entitlement layer are private. A private app may depend on the public core.
- **The free docs keep the preview/marketing surface.** Paid source lives in the Pro docs app and the Pro package. The Pro docs app authenticates and server-renders code only for entitled users; unauthenticated clients must not receive the source in the payload.
- **Template CSS stays a copied file in user land.** The Pro installer writes `<name>.html.heex` and `<name>.css` into the host app, then appends the stylesheet import. Do not inline structural template CSS into `style` attributes, and do not resolve the stylesheet from `deps/`; import the copy in the host's asset pipeline.
- **The paywall protects access to source and installation artifacts, not rendered CSS/HTML.** A public preview may expose the visual design; that is accepted. Do not distort the component architecture to hide it.
- **If one docs deployment is preferred over two apps,** build the Pro-enabled deployment from a private build/overlay that includes the private package. Keep the public docs build free of Pro assets; do not maintain two independent docs UIs.

**Deferred:**

- [ ] After the current template organization work ships, extract the public docs core and create the private Pro docs app.
- [ ] Move the dashboard template HEEx/CSS, and future templates, out of the public docs app into `flint_ui_pro`.
- [ ] Add `mix flint.pro.add <template>` with copy, import, required-components output, `--force`, and no-overwrite-by-default behavior.
- [ ] Add a per-template manifest for source files, destination paths, import lines, required components, and version.
- [ ] Add entitlement/auth to the Pro docs app and gate template source/CSS; the public docs links to it.
- [ ] Reuse the public docs core from the Pro docs app instead of copying `Preview`, `CodeBlock`, `Markdown`, layouts, or nav primitives.
- [ ] Parameterize the public docs template catalog so free and Pro catalogs are configured per app/deployment.
- [ ] Decide the public preview surface once Pro source leaves the public repo (screenshot, teaser, or live preview from a private service).
- [ ] Document Pro licensing, installation, updates, and the public/private boundary.

**Open questions:**

- Private delivery: private Git dependency, private Hex repository, or licensed archive/download?
- Should `flint_ui_docs` become an actual package now, or stay internal to the public repo until the Pro app needs it?
- Does the Pro docs app live on the same domain behind a route, or on a subdomain?
