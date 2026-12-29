# Image component docs page (planned)

## Status

Planned, not implemented. The docs design is in-flight, so this note captures
the page plan for reuse when the component-page conventions settle. The
inputs the page reads already exist and are docs-ready:

- `FlintUI.Base.Image`'s `@moduledoc` (prose, examples, accessibility,
  keyboard) — the catalog reads its first paragraph.
- `FlintUI.Registry.Image` (props, vars, tokens, related) — feeds the
  reference tables and controls.
- `@flint_schema` parts/states — feeds the anatomy tables and parts demo.
- `priv/templates/styled/image.ex.eex` `@doc` — the styled wrapper summary.

## Where it plugs in

Two layers, per the current docs architecture:

1. **Convention-based page** — the component reference (`component_live` /
   `component_reference`) renders from the registry and moduledoc. No
   per-component code needed for the API tables, anatomy, and prose.
2. **Enhancement module** — `FlintUIDocsWeb.Enhancement.Components.Image`,
   following the Button pattern (`example/3`, `init/1`, `render/2`,
   `controls:`), for live previews with prop controls.

## Proposed examples

| Example id | Shows | Controls |
| --- | --- | --- |
| `image-basic` | Default render, sized by `width`/`height` | `fit`, `radius` |
| `image-placeholder` | Blur-up placeholder behind a slow image | `fit` |
| `image-picture` | `:source` slots wrapping the img in `<picture>` | — |
| `image-fallback` | Error state: broken src reveals the fallback | — |

Preview constraints (from `docs/AGENTS.md`):

- Previews and snippets use `fl-*` utilities only, never Tailwind classes.
- A `style` attribute is allowed for values no utility covers (such as a
  fixed `block-size` to make `fit` visible).
- Prop → `data-*` mappings are the contract in playgrounds: assert
  `fit` → `data-fit` and `radius` → `data-radius` in the enhancement
  controls, the same mappings `test/styled/image_test.exs` asserts.

## Demo requirements to resolve when implementing

- **Bundled JS.** The `loaded`/`error` states and the placeholder/fallback
  swaps are driven by `flint.js` (`installImageState`). The docs app must
  load the bundle for the placeholder and fallback examples to animate;
  check how the avatar page handles its equivalent dependency.
- **Error demo.** The fallback example needs an image that fails: a
  deliberately broken `src`, or a JS-toggled state. Prefer a broken src so
  the demo exercises the real code path.
- **Slow-load demo.** The placeholder example needs a perceptible load;
  a large remote image or an artificial delay. Decide with the docs design.
- **Nav placement.** The registry declares `related: [:avatar]`; confirm
  the sidebar grouping when the nav design settles.

## Sections

The page prose comes from the moduledoc; the enhancement adds the examples
above. Suggested section order: usage examples → placeholder → picture
sources → fallback → anatomy (parts/states tables, automatic) →
accessibility (from the moduledoc) → API reference (automatic).
