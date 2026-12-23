defmodule FlintUI.Base.DataListItemLabel do
  @moduledoc """
  The term of one data list item.

  Renders a native `<dt>`. Place it before the matching
  `data_list_item_value` inside a `FlintUI.Base.data_list_item`:

      <FlintUI.Base.data_list_item_label>Email</FlintUI.Base.data_list_item_label>

  The label is the name of the field, not its value. The description list
  relationship comes from the element itself, so no ARIA role is needed.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "[data-element]",
          value: "data_list_item_label",
          doc: "Identifies the component type."
        },
        %{name: "[data-part]", value: "label", doc: "Identifies the term element of the item."}
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :data_list_item_label,
      type: :data,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "data_list_item_label",
        "data-part" => "label"
      }
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The label text or content."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <dt {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </dt>
    """
  end
end
