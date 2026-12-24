defmodule FlintUI.Base.DataListItem do
  @moduledoc """
  One label-value pair in a data list.

  The item renders a `<div>` that groups its term (`<dt>`) and definition
  (`<dd>`). That grouping is part of the description-list content model, and
  it gives the pair one grid item for the list layout. The term and the
  definition come from the `:label` and `:value` slots:

      <FlintUI.Base.data_list_item>
        <:label>Name</:label>
        <:value>John Doe</:value>
      </FlintUI.Base.data_list_item>

  Render the item inside `FlintUI.Base.data_list` and put the label before the
  value. `orientation` controls how the pair is arranged: `"horizontal"` (the
  default) puts the label beside the value, while `"vertical"` stacks the
  label above the value.

  `label_position="end"` places the label after the value visually. The DOM
  keeps the label before the value, so the description-list semantics stay
  valid.

  Both slots accept a `class` attribute for per-part styling:

      <FlintUI.Base.data_list_item>
        <:label class="fl-text-xs">Email</:label>
        <:value class="fl-text-toned">john@example.com</:value>
      </FlintUI.Base.data_list_item>
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "data_list_item", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "Identifies the item element that groups the label and value."
        },
        %{
          name: "[data-orientation]",
          value: "\"horizontal\" | \"vertical\"",
          doc: "Whether the label sits beside or above its value."
        },
        %{
          name: "[data-label-position]",
          value: "\"start\" | \"end\"",
          doc:
            "Whether the label is laid out before or after its value. `end` is visual only; the DOM keeps the label first."
        }
      ],
      label: [
        %{
          name: "[data-part]",
          value: "label",
          doc: "Identifies the term element of the item."
        }
      ],
      value: [
        %{
          name: "[data-part]",
          value: "value",
          doc: "Identifies the definition element of the item."
        }
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :data_list_item,
      type: :data,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root: %{
        "data-element" => "data_list_item",
        "data-part" => "root",
        "data-orientation" => assigns.orientation,
        "data-label-position" => assigns.label_position
      },
      label: %{"data-part" => "label"},
      value: %{"data-part" => "value"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :orientation,
        type: :string,
        default: "horizontal",
        values: ~w(horizontal vertical),
        doc: "Whether the label sits beside its value (`horizontal`) or above it (`vertical`)."
      },
      %{
        name: :label_position,
        type: :string,
        default: "start",
        values: ~w(start end),
        doc:
          "Whether the label is laid out before (`start`) or after (`end`) its value. `end` is visual only.
          The DOM keeps the label first for valid description-list semantics."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :label,
        required: true,
        doc: "The term of the pair, rendered as a `<dt>` before the value.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the term element."}
        ]
      },
      %{
        name: :value,
        required: true,
        doc: "The definition of the pair, rendered as a `<dd>` after the label.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the definition element."}
        ]
      }
    ]
  )

  @impl true
  def render(assigns) do
    assigns =
      assign(assigns,
        label_attrs: part_attrs(assigns.flint_parts[:label], assigns.label),
        value_attrs: part_attrs(assigns.flint_parts[:value], assigns.value)
      )

    ~H"""
    <div {@rest} {@flint_parts[:root]}>
      <dt {@label_attrs}>{render_slot(@label)}</dt>
      <dd {@value_attrs}>{render_slot(@value)}</dd>
    </div>
    """
  end

  # The slot `class` is caller-driven: merge it into the part attributes only
  # when present, so no empty class attribute is rendered.
  defp part_attrs(attrs, [entry | _]) do
    case Map.get(entry, :class) do
      class when class in [nil, ""] -> attrs
      class -> Map.put(attrs, "class", class)
    end
  end

  defp part_attrs(attrs, _), do: attrs
end
