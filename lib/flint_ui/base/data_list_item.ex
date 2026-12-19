defmodule FlintUI.Base.DataListItem do
  @moduledoc """
  One label-value pair in a data list.

  The item renders a `<div>` that groups its `data_list_item_label` and
  `data_list_item_value`. That grouping is part of the description-list
  content model, and it gives the pair one grid item for the list layout.

      <FlintUI.data_list_item>
        <FlintUI.data_list_item_label>Email</FlintUI.data_list_item_label>
        <FlintUI.data_list_item_value>john@example.com</FlintUI.data_list_item_value>
      </FlintUI.data_list_item>

  Render the item inside `FlintUI.data_list` and put the label before the
  value. `orientation` controls how the pair is arranged: `"horizontal"` (the
  default) puts the label beside the value, while `"vertical"` stacks the
  label above the value.

  `label_position="end"` places the label after the value visually. The DOM
  keeps the label before the value, so the description-list semantics stay
  valid.
  """

  use FlintUI.Component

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
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "[data-element]",
          value: "data_list_item",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the item element that groups the label and value."
        },
        %Meta.PartAttr{
          name: "[data-orientation]",
          value: ~s("horizontal" | "vertical"),
          description: "Whether the label sits beside or above its value."
        },
        %Meta.PartAttr{
          name: "[data-label-position]",
          value: ~s("start" | "end"),
          description:
            "Whether the label is laid out before or after its value. `end` is visual only; the DOM keeps the label first."
        }
      ]
    ]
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

  attr :flint_parts, :map, default: nil, doc: false

  attr :orientation, :string,
    default: "horizontal",
    values: ~w(horizontal vertical),
    doc: "Whether the label sits beside its value (`horizontal`) or above it (`vertical`)."

  attr :label_position, :string,
    default: "start",
    values: ~w(start end),
    doc:
      "Whether the label is laid out before (`start`) or after (`end`) its value. `end` is visual only; the DOM keeps the label first for valid description-list semantics."

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :inner_block, required: true, doc: "The item label and value."

  @impl true
  def render(assigns) do
    ~H"""
    <div {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </div>
    """
  end
end
