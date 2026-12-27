defmodule FlintUIDocsWeb.ComponentReference do
  @moduledoc false

  use FlintUIDocsWeb, :html

  alias FlintUIDocs.Components

  @doc false

  attr :rows, :list, required: true

  def keyboard(assigns) do
    ~H"""
    <section :if={@rows != []} aria-labelledby="module-keyboard" class="docs-keyboard">
      <h2 id="module-keyboard" class="docs-section-title">Keyboard</h2>
      <div class="docs-table-wrapper">
        <table class="docs-table" data-reference="keyboard">
          <thead>
            <tr>
              <th scope="col">Key</th><th scope="col">Action</th>
            </tr>
          </thead>
          <tbody>
            <tr :for={row <- @rows}>
              <td><code>{row.keys}</code></td>
              <td>{row.description}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>
    """
  end

  @doc false

  attr :document, :map, required: true
  attr :layer, :atom, required: true

  def api(assigns) do
    %{attrs: attrs, slots: slots} = api_rows(assigns.document, assigns.layer)

    assigns =
      assign(assigns,
        attrs: attrs,
        slots: slots,
        base?: assigns.layer == :base
      )

    ~H"""
    <section
      id="api-panel"
      data-tab-panel="api"
      data-layer={@layer}
      class="docs-api-panel fl-stack fl-gap-lg"
    >
      <div class="docs-api-toolbar">
        <p :if={not @base?} class="fl-text-sm fl-text-toned">
          Styled props and forwarded base attributes, together.
        </p>
        <p :if={@base?} class="fl-text-sm fl-text-toned">
          Base API from <code>{inspect(@document.base_module)}</code>.
        </p>
        <button
          id="base-api-toggle"
          type="button"
          class="docs-layer-toggle"
          phx-click="toggle_base"
          aria-pressed={to_string(@base?)}
        >
          {if @base?, do: "Show component API", else: "Base only"}
        </button>
      </div>

      <section aria-labelledby="api-attributes">
        <h2 id="api-attributes" class="docs-section-title">Attributes</h2>
        <.attrs_table
          rows={@attrs}
          reference="attrs"
          layer={@layer}
          show_origin={not @base?}
        />
      </section>

      <section aria-labelledby="api-slots">
        <h2 id="api-slots" class="docs-section-title">Slots</h2>
        <.slots_table
          rows={@slots}
          reference="slots"
          layer={@layer}
          show_origin={not @base?}
        />
      </section>

      <section :if={@document.commands != []} aria-labelledby="api-commands">
        <h2 id="api-commands" class="docs-section-title">Commands</h2>
        <div class="docs-table-wrapper">
          <table class="docs-table" data-reference="commands">
            <thead>
              <tr>
                <th scope="col">Command</th>
                <th scope="col">Payload</th>
                <th scope="col">Result</th>
                <th scope="col">Description</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={command <- @document.commands}>
                <td><code>{command.name}</code></td>
                <td>{command.payload}</td>
                <td>{command.result}</td>
                <td>{command.doc}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section :if={@document.events != []} aria-labelledby="api-events">
        <h2 id="api-events" class="docs-section-title">Events</h2>
        <div class="docs-table-wrapper">
          <table class="docs-table" data-reference="events">
            <thead>
              <tr>
                <th scope="col">Event</th><th scope="col">Source</th><th scope="col">Description</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={event <- @document.events}>
                <td><code>{event.name}</code></td>
                <td>{event.source}</td>
                <td>{event.doc}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>
    </section>
    """
  end

  @doc false

  attr :document, :map, required: true

  def css(assigns) do
    ~H"""
    <section id="css-panel" data-tab-panel="css" class="docs-css-panel fl-stack fl-gap-lg">
      <section :if={@document.parts != []} aria-labelledby="css-parts">
        <h2 id="css-parts" class="docs-section-title">CSS parts</h2>
        <div class="docs-table-wrapper">
          <table class="docs-table" data-reference="parts">
            <thead>
              <tr>
                <th scope="col">Part</th>
                <th scope="col">Hook</th>
                <th scope="col">Selector</th>
                <th scope="col">Description</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={part <- @document.parts}>
                <td><code>{part.name}</code></td>
                <td><code>{part.hook}</code></td>
                <td><code>{part.selector}</code></td>
                <td>{part.description}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section :if={@document.parts_attrs != []} aria-labelledby="dom-attributes">
        <h2 id="dom-attributes" class="docs-section-title">DOM attributes</h2>
        <div class="fl-stack fl-gap-lg">
          <section :for={{part, attrs} <- @document.parts_attrs}>
            <h3 class="docs-subsection-title">{part}</h3>
            <div class="docs-table-wrapper">
              <table class="docs-table" data-reference="part-attrs" data-part={part}>
                <thead>
                  <tr>
                    <th scope="col">Attribute</th>
                    <th scope="col">Value</th>
                    <th scope="col">Description</th>
                  </tr>
                </thead>
                <tbody>
                  <tr :for={attr <- attrs}>
                    <td><code>{attr.name}</code></td>
                    <td><code>{attr.value}</code></td>
                    <td>{attr.description}</td>
                  </tr>
                </tbody>
              </table>
            </div>
          </section>
        </div>
      </section>

      <section :if={@document.styled_api.props != []} aria-labelledby="property-hooks">
        <h2 id="property-hooks" class="docs-section-title">Property hooks</h2>
        <div class="docs-table-wrapper">
          <table class="docs-table" data-reference="prop-hooks">
            <thead>
              <tr>
                <th scope="col">Property</th>
                <th scope="col">Hook</th>
                <th scope="col">Default</th>
                <th scope="col">Values</th>
                <th scope="col">Description</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={prop <- @document.styled_api.props} data-prop={prop.name}>
                <td><code>{prop.name}</code></td>
                <td><code>{prop.hook}</code></td>
                <td><code>{format_value(prop.default)}</code></td>
                <td>{format_values(prop.values)}</td>
                <td>{prop.doc}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section :if={@document.states != []} aria-labelledby="states">
        <h2 id="states" class="docs-section-title">State selectors</h2>
        <div class="docs-table-wrapper">
          <table class="docs-table" data-reference="states">
            <thead>
              <tr>
                <th scope="col">State</th>
                <th scope="col">Selector</th>
                <th scope="col">Description</th>
              </tr>
            </thead>
            <tbody>
              <tr :for={state <- @document.states}>
                <td><code>{state.name}</code></td>
                <td><code>{state.selector}</code></td>
                <td>{state.description}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </section>

      <section
        :if={@document.styled_api.vars != [] or @document.css_vars != []}
        aria-labelledby="css-variables"
      >
        <h2 id="css-variables" class="docs-section-title">CSS variables</h2>
        <div class="fl-stack fl-gap-lg">
          <div :if={@document.styled_api.vars != []} class="docs-table-wrapper">
            <table class="docs-table" data-reference="styled-css-vars">
              <thead>
                <tr>
                  <th scope="col">Variable</th>
                  <th scope="col">Default</th>
                  <th scope="col">Description</th>
                </tr>
              </thead>
              <tbody>
                <tr :for={var <- @document.styled_api.vars}>
                  <td><code>{var.name}</code></td>
                  <td><code>{var.default}</code></td>
                  <td>{var.doc}</td>
                </tr>
              </tbody>
            </table>
          </div>
          <div :if={@document.css_vars != []} class="docs-table-wrapper">
            <table class="docs-table" data-reference="runtime-css-vars">
              <thead>
                <tr>
                  <th scope="col">Variable</th><th scope="col">Description</th>
                </tr>
              </thead>
              <tbody>
                <tr :for={var <- @document.css_vars}>
                  <td><code>{var.name}</code></td>
                  <td>{var.description}</td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>
      </section>

      <section
        :if={@document.styled_api.tokens != [] or @document.styled_api.primitives != []}
        id="theme-contract"
        data-reference-section="theme"
        aria-labelledby="theme-contract-title"
      >
        <h2 id="theme-contract-title" class="docs-section-title">Theme contract</h2>
        <div class="fl-stack fl-gap-sm">
          <p :if={@document.styled_api.tokens != []} data-theme-tokens>
            <strong>Tokens:</strong>
            <code :for={token <- @document.styled_api.tokens} class="docs-inline-item">{token}</code>
          </p>
          <p :if={@document.styled_api.primitives != []} data-theme-primitives>
            <strong>Primitives:</strong>
            <code :for={primitive <- @document.styled_api.primitives} class="docs-inline-item">
              {primitive}
            </code>
          </p>
        </div>
      </section>
    </section>
    """
  end

  @doc false

  attr :relations, :map, required: true

  def relations(assigns) do
    assigns =
      assign(assigns, :groups, [
        {"related", "Related", assigns.relations.related},
        {"dependencies", "Built with", assigns.relations.dependencies}
      ])

    ~H"""
    <nav
      :if={Enum.any?(@groups, fn {_key, _label, names} -> names != [] end)}
      aria-label="Component relations"
      class="docs-relations fl-cluster fl-gap-md"
    >
      <div :for={{key, label, names} <- @groups} :if={names != []} data-relation={key}>
        <span class="fl-text-sm fl-font-medium">{label}:</span>
        <ul class="fl-cluster fl-gap-sm">
          <li :for={name <- names}>
            <.link :if={Components.enabled?(name)} navigate={Components.route(name)}>
              {FlintUI.Docs.title(name)}
            </.link>
            <span :if={not Components.enabled?(name)}>{FlintUI.Docs.title(name)}</span>
          </li>
        </ul>
      </div>
    </nav>
    """
  end

  @doc false

  attr :rows, :list, required: true
  attr :reference, :string, required: true
  attr :layer, :atom, required: true
  attr :show_origin, :boolean, default: false

  defp attrs_table(assigns) do
    ~H"""
    <div class="docs-table-wrapper">
      <table class="docs-table" data-reference={@reference} data-layer={@layer}>
        <thead>
          <tr>
            <th scope="col">Attribute</th>
            <th scope="col">Type</th>
            <th scope="col">Default</th>
            <th scope="col">Values</th>
            <th :if={@show_origin} scope="col">Origin</th>
            <th scope="col">Description</th>
          </tr>
        </thead>
        <tbody>
          <tr :for={attr <- @rows} data-attr={attr.name} data-origin={attr.origin}>
            <td>
              <code>{attr.name}</code>
              <span :if={attr.required} class="docs-required">required</span>
            </td>
            <td>{attr.type}</td>
            <td><code>{format_value(attr.opts[:default])}</code></td>
            <td>{format_values(attr.opts[:values])}</td>
            <td :if={@show_origin}>{origin_label(attr.origin)}</td>
            <td>{attr.doc}</td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc false

  attr :rows, :list, required: true
  attr :reference, :string, required: true
  attr :layer, :atom, required: true
  attr :show_origin, :boolean, default: false

  defp slots_table(assigns) do
    ~H"""
    <div class="docs-table-wrapper">
      <table class="docs-table" data-reference={@reference} data-layer={@layer}>
        <thead>
          <tr>
            <th scope="col">Slot</th>
            <th scope="col">Required</th>
            <th :if={@show_origin} scope="col">Origin</th>
            <th scope="col">Description</th>
          </tr>
        </thead>
        <tbody>
          <tr
            :for={slot <- @rows}
            data-slot={slot.name}
            data-required={to_string(slot.required)}
            data-origin={slot.origin}
          >
            <td><code>{slot.name}</code></td>
            <td>{if slot.required, do: "yes", else: "no"}</td>
            <td :if={@show_origin}>{origin_label(slot.origin)}</td>
            <td>{slot.doc}</td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  @doc false

  defp api_rows(document, :base) do
    %{
      attrs: Enum.map(document.base_api.attrs, &Map.put(&1, :origin, :base)),
      slots: Enum.map(document.base_api.slots, &Map.put(&1, :origin, :base))
    }
  end

  defp api_rows(document, :component) do
    styled_names = MapSet.new(document.styled_api.attrs, & &1.name)
    base_slot_names = MapSet.new(document.base_api.slots, & &1.name)

    styled_attrs = Enum.map(document.styled_api.attrs, &Map.put(&1, :origin, :styled))

    forwarded_attrs =
      document.base_api.attrs
      |> Enum.reject(&MapSet.member?(styled_names, &1.name))
      |> Enum.map(&Map.put(&1, :origin, :base))

    slots =
      Enum.map(document.styled_api.slots, fn slot ->
        origin = if MapSet.member?(base_slot_names, slot.name), do: :base, else: :styled
        Map.put(slot, :origin, origin)
      end)

    %{
      attrs: Enum.sort_by(styled_attrs ++ forwarded_attrs, & &1.name),
      slots: slots
    }
  end

  @doc false

  attr :status, :atom, required: true
  attr :class, :any, default: nil

  def status_badge(assigns) do
    assigns =
      assigns
      |> assign(:color, status_badge_color(assigns.status))
      |> assign(:icon, status_icon(assigns.status))

    ~H"""
    <.badge
      class={["capitalize", @class]}
      variant="subtle"
      color={@color}
      size="sm"
      icon={@icon}
    >
      {to_string(@status)}
    </.badge>
    """
  end

  defp status_badge_color(:stable), do: "info"
  defp status_badge_color(:draft), do: "warning"
  defp status_badge_color(_status), do: "neutral"

  defp status_icon(:stable), do: "lucide-badge-check"
  defp status_icon(:draft), do: "lucide-pencil-ruler"
  defp status_icon(:deprecated), do: "lucide-archive"

  defp origin_label(:styled), do: "Styled"
  defp origin_label(:base), do: "Base"

  defp format_value(nil), do: "—"
  defp format_value(value) when is_list(value), do: format_values(value)
  defp format_value(value), do: to_string(value)

  defp format_values(nil), do: "—"
  defp format_values(values), do: Enum.map_join(values, ", ", &to_string/1)
end
