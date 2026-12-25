# Installation

## 1. Add the dependencies

```elixir
def deps do
  [
    {:flint_ui, "~> 0.1.0"}
  ]
end
```

```bash
mix deps.get
cd assets && npm install flint_ui
```

The setup tasks use Igniter. Phoenix 1.8 apps include it, older apps also need
`{:igniter, "~> 0.8"}`.

## 2. Run setup

```bash
mix flint.setup
```

Setup adds `use FlintUI` to your HTML helpers, imports the theme and utilities,
registers the JavaScript hooks, and enables the JIT stylesheet. Review the
changes and notices from Igniter.

## 3. Replace generated CoreComponents

Setup does not remove Phoenix's generated components. Importing both modules
makes shared names such as `input` and `flash_group` ambiguous.

For a full migration:

1. Remove `import MyAppWeb.CoreComponents` from the HTML helpers in
   `lib/my_app_web.ex`.
2. Delete the generated `flash_group` function from
   `lib/my_app_web/components/layouts.ex`.
3. Replace `<Layouts.flash_group flash={@flash} />` with
   `<FlintUI.flash_group flash={@flash} />`.
4. Delete `MyAppWeb.CoreComponents` when no calls remain.

For a gradual migration, keep CoreComponents and restrict FlintUI with
`use FlintUI, only: [...]` or `use FlintUI, except: [...]`.

## 4. Verify

Run `mix test` and start your app. Continue to the [Quickstart](quickstart.md).
