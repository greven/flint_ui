# Introduction

FlintUI provides accessible, themeable components for Phoenix LiveView
in two layers. Tailwind is optional.

## Choose a layer

- **Styled components** are the default. Use `FlintUI` for theme CSS and props
  that cover common visual variants.
- **Headless base components** use `FlintUI.Base` when you want to own the
  markup and CSS while keeping the component behavior and accessibility.

Both layers expect the caller to have Phoenix's component setup, such as
`use Phoenix.Component` or `use Phoenix.LiveView`.

## Start building

[Install FlintUI](installation.md), then follow the
[Quickstart](quickstart.md) to render a component and handle a LiveView event.
