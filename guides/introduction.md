FlintUI is a collection of accessible, base (unstyled) and styled UI components for Phoenix
LiveView. It provides a set of building blocks that can be easily styled and customized to fit
any design system or generated fully styled and customizable UI components. Each component and
design token is designed with accessibility in mind, ensuring that your applications are
usable by everyone.

## Usage

FlintUI ships accessible, unstyled components, plus a styled layer you generate into your own app.
Theming is plain CSS, so Tailwind is optional.

To use FlintUI it depends on what type of components you are using, if you want the base
unstyled components, you simply call `use FlintUI` in your module and then use the
provided components in your templates. To make use of the fully styled components,
you need to:

    1. Run `mix flint.setup` which uses Igniter to setup FlintUI in your project.
    2. Generate the styled components you need (i.e., `mix flint.add button`) or
      simply add every component with `mix flint.add --all`.
    3. You can then call the components from your templates (i.e.,
      `<.button phx-click="save">Save</.button>`).

Refer to the provided mix tasks for additional details.

## Options

    * `:only` / `:except` - restrict which components are imported.
    * `:prefix` - generate `<prefix>_<name>` wrappers in the caller instead of
      importing the unprefixed ones.

## Available Components

    - `button`
