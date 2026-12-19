defmodule FlintUI.Base.DataListItemValue do
  @moduledoc """
  The definition of one data list item.

  Renders a native `<dd>`. Place it after the matching `data_list_item_label`
  inside a `FlintUI.data_list_item`:

      <FlintUI.data_list_item_value>john@example.com</FlintUI.data_list_item_value>

  The value can contain any flow content, including links or a stacked set of
  values. The description list relationship comes from the element itself, so
  no ARIA role is needed.
  """

  use FlintUI.Component

  @impl true
  def meta do
    %Meta{
      name: :data_list_item_value,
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
          value: "data_list_item_value",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "value",
          description: "Identifies the definition element of the item."
        }
      ]
    ]
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "data_list_item_value",
        "data-part" => "value"
      }
    }
  end

  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :inner_block, required: true, doc: "The value content."

  @impl true
  def render(assigns) do
    ~H"""
    <dd {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </dd>
    """
  end
end
