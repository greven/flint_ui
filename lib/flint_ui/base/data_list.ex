defmodule FlintUI.Base.DataList do
  @moduledoc """
  Displays label-value pairs as a description list.

  Use a data list for read-only details such as the fields of a record. It is
  not a bullet list; use `FlintUI.Base.list` for that, or `FlintUI.Base.item` when the
  row needs media or actions. Each item pairs a term with its value in a native
  `<dl>`:

      <FlintUI.Base.data_list>
        <FlintUI.Base.data_list_item>
          <FlintUI.Base.data_list_item_label>Name</FlintUI.Base.data_list_item_label>
          <FlintUI.Base.data_list_item_value>John Doe</FlintUI.Base.data_list_item_value>
        </FlintUI.Base.data_list_item>
        <FlintUI.Base.data_list_item>
          <FlintUI.Base.data_list_item_label>Email</FlintUI.Base.data_list_item_label>
          <FlintUI.Base.data_list_item_value>john@example.com</FlintUI.Base.data_list_item_value>
        </FlintUI.Base.data_list_item>
      </FlintUI.Base.data_list>

  `size` sets the type scale of the whole list. `orientation` arranges the
  items: `"vertical"` (the default) stacks them, while `"horizontal"` lays them
  out as a wrapping cluster. Set `orientation` on each `data_list_item` to
  choose whether its label sits beside or above its value.

  `divided` draws a separator between adjacent items in a vertical list; it is
  ignored for a horizontal list.

  ## Accessibility

  The list renders a native `<dl>`, and each item is a `<div>` grouping its
  `<dt>` and `<dd>` children. Browsers expose the description-list relationship,
  so no ARIA roles are needed. Keep the label before the value: the label names
  the term and the value defines it.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "data_list", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the data list root element."},
        %{
          name: "[data-size]",
          value: "\"xs\" | \"sm\" | \"md\" | \"lg\" | \"xl\"",
          doc: "Identifies the type scale of the list."
        },
        %{
          name: "[data-orientation]",
          value: "\"horizontal\" | \"vertical\"",
          doc: "How the items are arranged: stacked or in a horizontal cluster."
        },
        %{
          name: "[data-divided]",
          value: "boolean",
          doc: "Present when separators are drawn between adjacent items."
        }
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :data_list,
      type: :data,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root: %{
        "data-element" => "data_list",
        "data-part" => "root",
        "data-size" => assigns.size,
        "data-orientation" => assigns.orientation,
        "data-divided" => assigns.divided and assigns.orientation == "vertical"
      }
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :size,
        type: :string,
        default: "md",
        values: ~w(xs sm md lg xl),
        doc: "The type scale of the list. Sets the font size and line height of every item."
      },
      %{
        name: :orientation,
        type: :string,
        default: "vertical",
        values: ~w(horizontal vertical),
        doc:
          "How the items are arranged. `vertical` stacks them; `horizontal` lays them out as a wrapping cluster."
      },
      %{
        name: :divided,
        type: :boolean,
        default: false,
        doc: "Draws a separator between adjacent items. Ignored for a horizontal list."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The data list items."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <dl {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </dl>
    """
  end
end
