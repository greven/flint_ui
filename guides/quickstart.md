# Quickstart

Complete [Installation](installation.md) first.

## Render a component

Setup adds `use FlintUI` to your HTML helpers. You can then render styled
components directly:

```heex
<.button variant="solid" color="primary">Save</.button>
```

In a standalone module, add `use Phoenix.Component` before `use FlintUI`.

## Handle an event

<!-- flint:example id="counter-basic" -->

```heex
<p>Count: {@count}</p>
<.button phx-click="increment">Increment</.button>
```

```elixir
def mount(_params, _session, socket) do
  {:ok, assign(socket, :count, 0)}
end

def handle_event("increment", _params, socket) do
  {:noreply, update(socket, :count, &(&1 + 1))}
end
```

Next, build a [form](forms.md) or customize the [theme](theming.md).
