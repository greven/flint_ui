# Customization

Start with the least invasive option: tokens, then `data-*` hooks, then
component ownership.

## 1. Override tokens

Set shared or component tokens after the theme import:

```css
@import "flint_ui/flint.css";

:root {
  --fl-radius: 0.5rem;
  --fl-color-primary: var(--fl-color-violet-600);
}
```

See [Theming](theming.md) for schemes, presets, and palette hues.

## 2. Target component hooks

Not every visual decision has an associated token.
Use the component's `data-*` hooks as the override escape hatch:

```css
[data-element="button"][data-variant="solid"] {
  text-transform: uppercase;
}
```

Keep overrides after the import. Unlayered app CSS also takes precedence
over the theme's layered CSS.

## 3. Eject a component

Eject only when you need to edit the component code:

```bash
mix flint.add button
```

The ejected function is a plain copy. You own it from then on; there is no
refresh task. Avoid duplicate imports:

```elixir
use FlintUI, except: [:button]
import MyAppWeb.Components, only: [button: 1]
```

## 4. Use headless components

Choose `FlintUI.Base` when you want to own the markup and CSS from the start.
See [Introduction](introduction.md) for the layered API.
