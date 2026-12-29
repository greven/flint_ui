# Image component

## Status

Phases 2 and 3 (base, JS, styled) are implemented and green:
`lib/flint_ui/base/image.ex` (registered in `lib/flint_ui/base.ex`),
`assets/src/lib/image.ts` (wired into `assets/src/index.ts`),
`lib/flint_ui/registry/image.ex` (registered in `lib/flint_ui/registry.ex`),
`priv/templates/styled/image.{ex.eex,css}`, and the base/styled tests with
the PartsContract checks. The docs inputs (base `@moduledoc`, styled
`@doc`, registry entry, `@flint_schema`) are in place and docs-ready.
Phases 4 and 5 are planned as design documents while the docs design is
in-flight: `design/image_docs.md` (future docs page) and
`design/image_integration.md` (future `guides/` page for the hex `image`
recipe). Decisions confirmed with the user: wrapper root, required
`width`/`height`, lean v1 scope, hex `image` integration as a docs recipe
only (no dependency, no helper module).

Implementation notes:

- The styled anatomy stacks the parts in one grid cell; the placeholder
  carries the same `width`/`height` attrs as the image, so the root keeps
  its reserved box while loading and on error. The JS therefore leaves the
  placeholder visible on error (with or without a fallback).
- The base gained a `root_attrs` connector (doc: false), the avatar pattern,
  so the styled wrapper can set its `data-image`/`data-fit`/`data-radius`
  hooks on the root.
- `width`/`height` are typed `:any` (integer or digit string), matching the
  HTML attributes; Phoenix validates literals against the declared type, and
  only `:any` accepts both `width={1280}` and `width="1280"`. The styled
  wrapper already accepted both through its global `rest`.

## Problem

FlintUI has no general-purpose image component. `FlintUI.Base.Avatar`
already solves image load/error state handling for its narrow case
(initials fallback), and the patterns there (wrapper root, `data-status`,
bundled JS state watcher) are the proven in-repo approach. A standalone
`Image` component should generalize them.

Reference points reviewed:

- The author's `nuno.site` `<.image>` (core_components.ex): `<picture>`
  with a `:source` slot, extension-swap srcset generation, blur-up
  placeholder via a JS hook, required `width`/`height`. Weaknesses:
  extension-replacement srcset hack is fragile, blur placeholders require
  pre-generated server files, no error fallback, no exposed state hooks.
- Mantine `Image`: minimal img wrapper, `fit` (object-fit), `fallbackSrc`.
- Nuxt `<NuxtImg>`: provider-based optimization, srcset/sizes generation.
  This is a build pipeline, not a component — out of scope for FlintUI.
- Next.js `<Image>`: required dimensions (CLS), `placeholder="blur"` +
  `blurDataURL`, `sizes`, load/error events.
- hex `image` (vix/libvips): server-side variant generation, thumbnails,
  placeholder generation. The natural companion pipeline.

## Decision

FlintUI ships the **rendering** component; optimization stays out of the
package (no accidental deps rule). The component's attr contract
(`src`, `srcset`, `sizes`, `width`, `height`, `placeholder_src`) is
deliberately exactly what an `image`/vix pipeline outputs, so integration
is by convention, documented as a recipe.

### Base (`lib/flint_ui/base/image.ex`)

Wrapper root, modeled on `FlintUI.Base.Avatar`:

- Root: `span` with `data-element="image"`, `data-part="root"`,
  `data-status="loading | loaded | error"`.
- Parts (DOM order): `root`, `image`, `placeholder`, `fallback`.
- Attrs:
  - `src` (required), `alt` (required; `""` for decorative),
    `width` / `height` (required integers, CLS hygiene).
  - `placeholder_src`: tiny blur image URL or data URI, rendered as the
    `placeholder` part behind the image; revealed/hidden by the bundled
    JS on load. Absent means no placeholder part.
  - `rest` `:global` forwarded to the `<img>` (`loading`, `decoding`,
    `fetchpriority`, `crossorigin`, `srcset`, `sizes`, …).
- Slots:
  - `:source` — `<source>` elements; when present the image is wrapped in
    `<picture>` inside the root (sources + img).
  - `:fallback` — content shown when the image fails to load (JS reveals
    it, mirroring avatar's error path).
- States: `loading` (server-rendered default), `loaded`, `error`
  (both set by the bundled script).

### JS (`assets/src/lib/image.ts`)

Follow `avatar-fallback.ts`: event delegation for `load`/`error` on
`img[data-part="image"]` inside `[data-element="image"]`, plus a scan of
already-`complete` images (SPA navigation safe). Sets `data-status` on the
root, hides the placeholder on load, reveals the fallback on error.
Factor the shared image-state logic so avatar and image use one utility
where it does not complicate either.

### Styled (registry + `priv/templates/styled/image.{ex.eex,css}`)

Lean v1 props: `fit` (object-fit: `cover`/`contain`/`fill`/`none`/
`scale-down`), `radius`. CSS is anatomy only: root `position: relative`,
image `width: 100%`, placeholder absolute + blurred, image paints over.
Respect the ≤6 `--fl-image-*` var cap; never define `--fl-image-radius`.

### Deferred (v2+)

- Caption slot with figure/figcaption semantics.
- `aspect` ratio presets in the styled layer.
- `fallback_src` attr (Mantine-style) as an alternative to the slot.

### hex `image` integration (docs recipe only)

A guide shows generating responsive variants, avif/webp sources, and a
tiny placeholder with `Image.thumbnail`/`Image.resize`, storing the
metadata next to the attachment, and feeding the component plain
`src`/`srcset`/`sizes`/`width`/`height`/`placeholder_src` attrs.
No dependency, no helper module in the package.

## Phases

1. This design note (delete once shipped and documented).
2. Base component + `image.ts` + `test/base/image_test.exs`
   (incl. the two `FlintUI.PartsContract` checks).
3. Styled: registry entry, EEx/CSS templates, `test/styled/image_test.exs`.
4. Docs page — planned in `design/image_docs.md`; implement when the
   docs design settles (enhancement module + convention-based page).
5. hex `image` integration recipe — drafted in
   `design/image_integration.md`; publish as a `guides/` page registered
   in `guides/manifest.exs`.

Run `mise exec -- mix flint.gen` to scaffold base/styled tests, and the
full check (`mix format && mix compile --warnings-as-errors && mix test`)
only before finishing.
