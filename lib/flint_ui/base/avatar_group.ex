defmodule FlintUI.Base.AvatarGroup do
  @moduledoc """
  Lays out several avatars as one overlapping unit.

  An avatar group is structural: it renders a root element and arranges its
  children, but it does not inspect or change them. Pass avatars directly as
  children:

      <FlintUI.Base.avatar_group label="Project members">
        <FlintUI.Base.avatar src={@ana.avatar_url} alt={@ana.name} />
        <FlintUI.Base.avatar src={@bo.avatar_url} alt={@bo.name} />
      </FlintUI.Base.avatar_group>

  The generated styled component adds the overlap, size cascade, and optional
  surface ring. Overflow is caller-controlled: render an extra avatar with
  fixed text, such as `text="+3"` and an `alt` such as `"3 more members"`, when
  there are more people than fit.

  ## Accessibility

  A group is a generic container. Give it an accessible name with `label` when
  the grouping is meaningful; that exposes it as a `group` landmark. The avatars
  keep their own accessible names and behavior.

  ## Keyboard

  The group adds no keyboard interaction. Avatars are not interactive.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "avatar_group", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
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
      name: :avatar_group,
      type: :element,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root:
        %{
          "data-element" => "avatar_group",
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
        default: "span",
        doc: "The HTML element to render the group as."
      },
      %{
        name: :label,
        type: :string,
        default: nil,
        doc:
          "An accessible name for the group. When set, the group is exposed with the `group` role."
      },
      %{
        name: :rest,
        type: :global,
        doc:
          "Additional HTML attributes. If you pass `role=\"group\"` yourself, the accessible name still comes from `label`."
      }
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The avatars to arrange."}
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

  defp put_role(attrs, assigns) do
    if Map.has_key?(Map.get(assigns, :rest, %{}), :role) do
      attrs
    else
      Map.put(attrs, "role", "group")
    end
  end
end
