# FlintUI

Accessible, themeable UI components for Phoenix LiveView — headless base
components plus styled components compiled from a single registry.

## Installation

Add `flint_ui` to your dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:flint_ui, "~> 0.1.0"}
  ]
end
```

The JavaScript hooks and the theme stylesheet ship as an npm package, so
install it in your assets directory too:

```bash
cd assets && npm install flint_ui
```

Then run the setup task:

```bash
mix flint.setup
```

`mix flint.setup` (and `mix flint.add`) are [Igniter](https://hex.pm/packages/igniter)
tasks, so the host app needs Igniter available — Phoenix 1.8 apps include it;
otherwise add `{:igniter, "~> 0.8"}` to your deps. Every wiring step can also be
done by hand: add `use FlintUI` to your HTML helpers, `@import "flint_ui/flint.css";`
to your app stylesheet, and merge the exported hooks into your `LiveSocket`.

This wires the styled components into your HTML helpers, imports the theme
stylesheet, registers the LiveView hooks, and enables the JIT utility
stylesheet.

## Usage

Styled components (the default choice):

```elixir
defmodule MyAppWeb.HTML do
  use Phoenix.Component
  use FlintUI
end
```

```heex
<.button variant="solid" color="primary">Save</.button>
<.input field={@form[:email]} type="email" label="Email" />
```

Headless base components, for full control over markup:

```elixir
defmodule MyAppWeb.Plain do
  use Phoenix.Component
  use FlintUI.Base
end
```

```heex
<.button phx-click="save">Save</.button>
```

or fully qualified when mixing both in one template:

```heex
<FlintUI.Base.button phx-click="save">Save</FlintUI.Base.button>
```

Both `use FlintUI` and `use FlintUI.Base` expect the module to already have the
Phoenix component setup (`use Phoenix.Component`, `use Phoenix.LiveView`, or
`use Phoenix.LiveComponent` — the standard HTML helpers have it); add
`use Phoenix.Component` first in a standalone module.

## Theming

The theme ships with the package. Import it in your app stylesheet and put
your overrides after the import:

```css
@import "flint_ui/flint.css";

:root {
  --fl-color-primary: var(--fl-color-violet-600);
  --fl-radius: 0.5rem;
}

/* Target the components' data-* hooks for anything the tokens don't cover */
[data-element="button"][data-variant="solid"] {
  text-transform: uppercase;
}
```

Custom palette hues are generated with `mix flint.palette brand --from
"#8b5cf6"` and imported after the theme.

## Owning a component's code

The styled components ship with the library, but you can eject any of them
into your own app when you want to edit the code directly:

```bash
mix flint.add button
```

The ejected function is a plain copy — there is no refresh task; you own the
code from there. Import your components module instead of (or alongside, with
`except:`) `use FlintUI`.

## Documentation

Documentation can be generated with [ExDoc](https://github.com/elixir-lang/ex_doc)
and published on [HexDocs](https://hexdocs.pm). Once published, the docs can
be found at <https://hexdocs.pm/flint_ui>.
