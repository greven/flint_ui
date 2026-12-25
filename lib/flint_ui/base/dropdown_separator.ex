defmodule FlintUI.Base.DropdownSeparator do
  @moduledoc """
  Separates groups of items inside a dropdown menu.

  The separator renders `role="separator"` and is not focusable:

      <FlintUI.Base.dropdown_item>Settings</FlintUI.Base.dropdown_item>
      <FlintUI.Base.dropdown_separator />
      <FlintUI.Base.dropdown_item intent="danger">Log out</FlintUI.Base.dropdown_item>

  Use a separator for a visual break between unrelated actions. Use a
  [group](`FlintUI.Base.DropdownGroup`) when the items share an accessible name.

  ## Accessibility

  The separator is a structural divider. It is not in the tab sequence and adds
  no keyboard behavior. It does not label the items around it; name a group
  instead when the relationship needs to be announced.

  ## Keyboard

  The separator is not interactive and adds no keyboard behavior.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "[data-element]",
          value: "dropdown_separator",
          doc: "Identifies the component type."
        },
        %{name: "[data-part]", value: "separator", doc: "Identifies the separator element."},
        %{name: "role", value: "separator", doc: "Exposes the static separator role."}
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :dropdown_separator,
      type: :overlay,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "dropdown_separator",
        "data-part" => "separator",
        "role" => "separator"
      }
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <div {@rest} {@flint_parts[:root]}></div>
    """
  end
end
