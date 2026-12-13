defmodule FlintUI.Base.ItemGroup do
  @moduledoc """
  Stacks related items into one group.

  An item group is structural: it arranges its children and never changes their
  behavior.

      <FlintUI.item_group>
        <FlintUI.item>
          <:title>Profile</:title>
          <:description>Name, email, and avatar.</:description>
        </FlintUI.item>
        <FlintUI.item>
          <:title>Security</:title>
          <:description>Passwords and sessions.</:description>
        </FlintUI.item>
      </FlintUI.item_group>

  Set `as="ul"` and render each item with `as="li"` when the group is a semantic
  list of items:

      <FlintUI.item_group as="ul">
        <FlintUI.item :for={member <- @members} as="li">
          <:title>{member.name}</:title>
        </FlintUI.item>
      </FlintUI.item_group>

  The group is a plain container with no implicit role. Pass `label` to expose it
  as a named `group` when the grouping is meaningful, or use native list
  semantics through `as`.
  """

  use FlintUI.Component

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
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "[data-element]",
          value: "item_group",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the item group root element."
        },
        %Meta.PartAttr{
          name: "role",
          value: ~s("group"),
          description:
            "Set to `\"group\"` when `label` is given, unless a `role` is passed explicitly."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible name, present when `label` is set."
        }
      ]
    ]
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

  attr :flint_parts, :map, default: nil, doc: false

  attr :as, :string,
    default: "div",
    doc:
      "The HTML element to render the group as. Use `\"ul\"` with items rendered as `\"li\"` for a semantic list."

  attr :label, :string,
    default: nil,
    doc: "An accessible name for the group. When set, the group is exposed with the `group` role."

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :inner_block, required: true, doc: "The items, and any content between them."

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
