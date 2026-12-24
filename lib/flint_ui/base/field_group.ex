defmodule FlintUI.Base.FieldGroup do
  @moduledoc """
  Groups related form fields into one vertical block.

  A field group lays out its children with one rhythm, so a form does not have
  to decide the space between fields at every call site. It is structural: it
  arranges its children and never changes their behavior. The generated styled
  component supplies `gap`; the headless component is the unstyled element
  underneath.

      <FlintUI.Base.field_group>
        <FlintUI.Base.input field={@form[:email]} label="Email" type="email" />
        <FlintUI.Base.input field={@form[:password]} label="Password" type="password" />
      </FlintUI.Base.field_group>

  Pass `legend` to render the group as a native `fieldset` with a `legend`:

      <FlintUI.Base.field_group legend="Account">
        <FlintUI.Base.input field={@form[:email]} label="Email" type="email" />
      </FlintUI.Base.field_group>

  The group only lays out fields and provides optional group semantics. Each
  field still owns its label, description, help, and errors.

  `description` adds supporting text between the legend and the fields. When the
  group has an `id`, the description gets the id `<id>-description` and the root
  links to it with `aria-describedby`. The description is most useful with
  `legend`, where the root is a `fieldset` and the text describes the named
  group.

  ## Accessibility

  Without `legend` the root is a plain `<div>` with no implicit role. With
  `legend` the root is a `<fieldset>` and the legend names it, so assistive
  technology announces the group around its controls. Keep the legend short and
  unique; it follows the same reading order as the fields.

  The group uses the native `fieldset` only when it has a legend. A `fieldset`
  without a legend has no accessible name, so the plain `div` is the default.
  Reach for a native `<fieldset>` directly when you need its group-wide
  behavior, such as `disabled` reaching every descendant, rather than this
  component's layout.

  ## Keyboard

  The group adds no keyboard interaction. Keyboard behavior comes from the
  fields inside it.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "field_group", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc:
            "Identifies the field group root, rendered as a `div` or, with `legend`, a native `fieldset`."
        },
        %{
          name: "aria-describedby",
          value: "string",
          doc: "The description id, appended to a caller-supplied value."
        }
      ],
      legend: [
        %{
          name: "[data-part]",
          value: "legend",
          doc: "The group label, rendered as a native `legend` when `legend` is set."
        }
      ],
      description: [
        %{
          name: "[data-part]",
          value: "description",
          doc:
            "Explanatory text shown between the legend and the fields and linked with `aria-describedby`
            when the root has an id."
        },
        %{name: "id", value: "string", doc: "The description id, derived from the group id."}
      ]
    ]
  ]

  alias FlintUI.Field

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
  def build_attrs(_assigns) do
    %{
      root: %{"data-element" => "field_group", "data-part" => "root"},
      legend: %{"data-part" => "legend"},
      description: %{"data-part" => "description"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{name: :id, type: :any, default: nil, doc: "The group id. Derives the description id."},
      %{
        name: :legend,
        type: :string,
        default: nil,
        doc:
          "An optional group name rendered as a native `legend`. When set, the root is a native `fieldset`."
      },
      %{
        name: :description,
        type: :string,
        default: nil,
        doc: "Explanatory text shown below the legend and linked with `aria-describedby`."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The fields, and any content between them."}
    ]
  )

  @impl true
  def render(assigns) do
    assigns = prepare(assigns)

    ~H"""
    <.dynamic_tag
      tag_name={if @legend, do: "fieldset", else: "div"}
      id={@id}
      {@root_rest}
      aria-describedby={@described_by}
      {@flint_parts[:root]}
    >
      <legend :if={@legend} {@flint_parts[:legend]}>{@legend}</legend>
      <p :if={@description} id={@description_id} {@flint_parts[:description]}>{@description}</p>
      {render_slot(@inner_block)}
    </.dynamic_tag>
    """
  end

  defp prepare(assigns) do
    description = Map.get(assigns, :description)
    description_id = Field.description_id(Map.get(assigns, :id), description)
    rest = Map.get(assigns, :rest, %{})
    described_by = Field.described_by(rest, [description_id])

    assign(assigns,
      description: description,
      description_id: description_id,
      described_by: if(described_by == "", do: nil, else: described_by),
      root_rest: Map.drop(rest, [:"aria-describedby", "aria-describedby"])
    )
  end
end
