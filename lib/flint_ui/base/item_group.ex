defmodule FlintUI.Base.ItemGroup do
  @moduledoc """
  Stacks related items into one group.

  An item group is structural: it arranges its children and never changes their
  behavior.

      <FlintUI.Base.item_group>
        <FlintUI.Base.item>
          <:title>Profile</:title>
          <:description>Name, email, and avatar.</:description>
        </FlintUI.Base.item>
        <FlintUI.Base.item>
          <:title>Security</:title>
          <:description>Passwords and sessions.</:description>
        </FlintUI.Base.item>
      </FlintUI.Base.item_group>

  Set `as="ul"` and render each item with `as="li"` when the group is a semantic
  list of items:

      <FlintUI.Base.item_group as="ul">
        <FlintUI.Base.item :for={member <- @members} as="li">
          <:title>{member.name}</:title>
        </FlintUI.Base.item>
      </FlintUI.Base.item_group>

  The group is a plain container with no implicit role. Pass `label` to expose it
  as a named `group` when the grouping is meaningful, or use native list
  semantics through `as`.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "item_group", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the item group root element."},
        %{
          name: "role",
          value: "\"group\"",
          doc: "Set to `\"group\"` when `label` is given, unless a `role` is passed explicitly."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name, present when `label` is set."
        }
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :item_group,
      type: :data,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root:
        %{
          "data-element" => "item_group",
          "data-part" => "root"
        }
        |> put_label(assigns)
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :as,
        type: :string,
        default: "div",
        doc:
          "The HTML element to render the group as. Use `\"ul\"` with items rendered as `\"li\"` for a semantic list."
      },
      %{
        name: :label,
        type: :string,
        default: nil,
        doc:
          "An accessible name for the group. When set, the group is exposed with the `group` role."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The items, and any content between them."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </.dynamic_tag>
    """
  end

  defp put_label(attrs, %{label: nil}), do: attrs

  defp put_label(attrs, assigns) do
    attrs
    |> Map.put("aria-label", assigns.label)
    |> put_role(assigns)
  end

  # A role passed by the caller wins; otherwise a labelled group defaults to `group`.
  defp put_role(attrs, assigns) do
    if Map.has_key?(Map.get(assigns, :rest, %{}), :role) do
      attrs
    else
      Map.put(attrs, "role", "group")
    end
  end
end
