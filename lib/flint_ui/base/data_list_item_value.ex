defmodule FlintUI.Base.DataListItemValue do
  @moduledoc """
  The definition of one data list item.

  Renders a native `<dd>`. Place it after the matching `data_list_item_label`
  inside a `FlintUI.Base.data_list_item`:

      <FlintUI.Base.data_list_item_value>john@example.com</FlintUI.Base.data_list_item_value>

  The value can contain any flow content, including links or a stacked set of
  values. The description list relationship comes from the element itself, so
  no ARIA role is needed.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "[data-element]",
          value: "data_list_item_value",
          doc: "Identifies the component type."
        },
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
      name: :data_list_item_value,
      type: :data,
      since: "0.1",
      status: :draft
    }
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

  schema_attrs(:render,
    attrs: [
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The value content."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <dd {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </dd>
    """
  end
end
