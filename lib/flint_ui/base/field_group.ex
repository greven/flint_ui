defmodule FlintUI.Base.FieldGroup do
  @moduledoc """
  Groups related form fields into one vertical block.

  A field group lays out its children with one rhythm, so a form does not have
  to decide the space between fields at every call site. It is structural: it
  arranges its children and never changes their behavior. The generated styled
  component supplies `gap`; the headless component is the unstyled element
  underneath.

      <FlintUI.field_group>
        <FlintUI.input field={@form[:email]} label="Email" type="email" />
        <FlintUI.input field={@form[:password]} label="Password" type="password" />
      </FlintUI.field_group>

  Pass `legend` to render the group as a native `fieldset` with a `legend`:

      <FlintUI.field_group legend="Account">
        <FlintUI.input field={@form[:email]} label="Email" type="email" />
      </FlintUI.field_group>

  The group only lays out fields and provides optional group semantics. Each
  field still owns its label, description, help, and errors.

  ## Accessibility

  Without `legend` the root is a plain `<div>` with no implicit role. With
  `legend` the root is a `<fieldset>` and the legend names it, so assistive
  technology announces the group around its controls. Keep the legend short and
  unique; it follows the same reading order as the fields.

  ## Keyboard

  The group adds no keyboard interaction. Keyboard behavior comes from the
  fields inside it.
  """

  use FlintUI.Component

  @impl true
  def meta do
    %Meta{
      name: :field_group,
      type: :layout,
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
          value: "field_group",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description:
            "Identifies the field group root, rendered as a `div` or, with `legend`, a native `fieldset`."
        }
      ],
      legend: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "legend",
          description: "The group label, rendered as a native `legend` when `legend` is set."
        }
      ]
    ]
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{"data-element" => "field_group", "data-part" => "root"},
      legend: %{"data-part" => "legend"}
    }
  end

  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  attr :legend, :string,
    default: nil,
    doc:
      "An optional group name rendered as a native `legend`. When set, the root is a native `fieldset`."

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :inner_block, required: true, doc: "The fields, and any content between them."

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag
      tag_name={if @legend, do: "fieldset", else: "div"}
      {@rest}
      {@flint_parts[:root]}
    >
      <legend :if={@legend} {@flint_parts[:legend]}>{@legend}</legend>
      {render_slot(@inner_block)}
    </.dynamic_tag>
    """
  end
end
