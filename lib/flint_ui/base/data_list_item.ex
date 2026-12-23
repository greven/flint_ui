defmodule FlintUI.Base.DataListItem do
  @moduledoc """
  One label-value pair in a data list.

  The item renders a `<div>` that groups its `data_list_item_label` and
  `data_list_item_value`. That grouping is part of the description-list
  content model, and it gives the pair one grid item for the list layout.

      <FlintUI.Base.data_list_item>
        <FlintUI.Base.data_list_item_label>Email</FlintUI.Base.data_list_item_label>
        <FlintUI.Base.data_list_item_value>john@example.com</FlintUI.Base.data_list_item_value>
      </FlintUI.Base.data_list_item>

  Render the item inside `FlintUI.Base.data_list` and put the label before the
  value. `orientation` controls how the pair is arranged: `"horizontal"` (the
  default) puts the label beside the value, while `"vertical"` stacks the
  label above the value.

  `label_position="end"` places the label after the value visually. The DOM
  keeps the label before the value, so the description-list semantics stay
  valid.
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
      }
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
          "Whether the label is laid out before (`start`) or after (`end`) its value. `end` is visual only; the DOM keeps the label first for valid description-list semantics."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The item label and value."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <div {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </div>
    """
  end
end
