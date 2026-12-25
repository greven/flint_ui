# Theming

FlintUI themes are plain CSS. Tailwind is optional.

## Override tokens

Setup imports the theme. Put your overrides after that import:

```css
@import "flint_ui/flint.css";

:root {
  --fl-color-primary: var(--fl-color-violet-600);
  --fl-radius: 0.5rem;
}
```

Semantic roles such as `primary`, `success`, and `danger` cover component
colors. Shared tokens control radius, spacing, type, and controls.

## Schemes and presets

Light and dark mode follow the browser by default. Force a scheme or apply a
preset on the root element:

```heex
<html data-color-scheme="dark" data-theme="mono">
```

## Add a palette hue

```bash
mix flint.palette brand --from "#8b5cf6" --write assets/css/flint-brand.css
```

The task writes the palette and imports it after the theme. Enable the new
color in `config.exs`:

```elixir
config :flint_ui, extra_hues: [:brand]
```

You can now use `color="brand"`. See [Customization](customization.md) for
component-level overrides.
