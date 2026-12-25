defmodule FlintUI.Base.AccordionItem do
  @moduledoc """
  A single collapsible section inside an accordion.

  Use it inside an [accordion](`FlintUI.Base.Accordion`); the accordion coordinates
  single mode, keyboard focus, and the "at least one open" guard. The item reuses
  the [collapsible](`FlintUI.Base.Collapsible`) behavior, so its open state,
  animation, and ARIA wiring match.

      <FlintUI.Base.accordion id="faq">
        <FlintUI.Base.accordion_item id="faq-shipping" label="Shipping" expanded>
          <:panel>Orders leave the warehouse in one business day.</:panel>
        </FlintUI.Base.accordion_item>
      </FlintUI.Base.accordion>

  Set `heading` to the surrounding heading level, or to `"none"` to omit the
  heading wrapper. The heading has no visual effect; it only supplies the
  semantic level. Give every item a stable `id`: it is the DOM id, the JS
  command target, and the base for the header and panel ids.

  ## Accessibility

  The header is a native `<button>` inside an `h2`–`h6` unless `heading` is
  `"none"`. The button carries `aria-expanded` and `aria-controls`; the panel is
  a `region` labelled by the header. A disabled item renders a native disabled
  button and its content stays in the DOM.

  The `:header` slot accepts arbitrary attributes and forwards them to the
  header button, so `phx-click`, `phx-value-*`, and custom `data-*` hooks work
  there. Its `class` is merged onto the button. Keep the header content
  non-interactive; the button itself is the control.

  The `:indicator` slot replaces the default chevron. An empty indicator slot
  renders no indicator. A custom indicator is not rotated automatically; target
  the item's `data-state` to drive its visuals.

  ## Keyboard

  - `Enter` / `Space` - toggles the focused header.
  - `ArrowDown` / `ArrowUp`, `Home` / `End` - provided by the parent accordion.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "id", value: "string", doc: "Unique item DOM id."},
        %{
          name: "phx-hook",
          value: "FlintUI.Collapsible",
          doc: "The collapsible hook that animates the panel and updates ARIA."
        },
        %{name: "[data-element]", value: "accordion_item", doc: "Identifies the item."},
        %{name: "[data-part]", value: "root", doc: "Identifies the item root."},
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state."
        },
        %{name: "[data-animate]", value: "boolean", doc: "Present while the panel is animating."},
        %{name: "[data-disabled]", value: "boolean", doc: "Present when the item is disabled."}
      ],
      heading: [
        %{
          name: "[data-part]",
          value: "heading",
          doc: "The heading wrapper around the trigger, omitted when `heading=\"none\"`."
        }
      ],
      header: [
        %{name: "id", value: "string", doc: "Derived from the item id; labels the panel."},
        %{
          name: "type",
          value: "button",
          doc: "Prevents the header from submitting an enclosing form."
        },
        %{name: "[data-part]", value: "trigger", doc: "Identifies the header button."},
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state."
        },
        %{name: "[data-disabled]", value: "boolean", doc: "Present when the header is disabled."},
        %{name: "aria-controls", value: "string", doc: "The ID of the controlled panel."},
        %{name: "aria-expanded", value: "true | false", doc: "Whether the panel is expanded."},
        %{name: "aria-disabled", value: "true | false", doc: "Whether the header is disabled."},
        %{name: "disabled", value: "boolean", doc: "Native disabled state for a disabled item."}
      ],
      indicator: [
        %{
          name: "[data-part]",
          value: "indicator",
          doc: "The default chevron or a custom indicator wrapper."
        },
        %{
          name: "[data-default]",
          value: "boolean",
          doc: "Present on the default chevron, which rotates when open."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The indicator is decorative; the header owns the accessible name."
        }
      ],
      content: [
        %{
          name: "id",
          value: "string",
          doc: "Derived from the item id; the panel the header controls."
        },
        %{name: "role", value: "region", doc: "Exposes the panel as a labelled region."},
        %{name: "aria-labelledby", value: "string", doc: "The ID of the header button."},
        %{name: "hidden", value: "boolean", doc: "Present while the panel is collapsed."},
        %{name: "[data-part]", value: "content", doc: "Identifies the animating panel wrapper."},
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state."
        },
        %{name: "[data-disabled]", value: "boolean", doc: "Present when the item is disabled."}
      ],
      panel: [
        %{
          name: "[data-part]",
          value: "panel",
          doc: "The padded panel body; the `:panel` slot class applies here."
        }
      ]
    ],
    states: [
      {"open", attr: "[data-state]", value: "open", doc: "The item is expanded."},
      {"closed", attr: "[data-state]", value: "closed", doc: "The item is collapsed."},
      {"animating", attr: "[data-animate]", doc: "Applied while the panel is animating."},
      {"disabled", attr: "[data-disabled]", doc: "The item is disabled."}
    ]
  ]

  alias FlintUI.Base.Collapsible

  @impl true
  def meta do
    %Meta{
      name: :accordion_item,
      type: :data,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{keys: "Enter", description: "Toggles the focused header."},
      %Meta.Keyboard{keys: "Space", description: "Toggles the focused header."}
    ]
  end

  @impl true
  def build_attrs(assigns) do
    id = assigns.id

    collapsible =
      Collapsible.build_attrs(%{
        id: id,
        open: assigns.expanded,
        disabled: assigns.disabled,
        hidden_until_found: false,
        on_open: nil,
        on_close: nil,
        on_toggle: nil
      })

    {header_class, header_attrs} = pop_attrs(List.first(assigns.header))
    {indicator_class, indicator_attrs} = pop_attrs(List.first(assigns.indicator))
    {panel_class, _panel_attrs} = pop_attrs(List.first(assigns.panel))

    root =
      collapsible.root
      |> Map.merge(%{"data-element" => "accordion_item", "data-part" => "root"})

    header =
      header_attrs
      |> Map.merge(collapsible.trigger)
      |> Map.put("id", "#{id}-header")
      |> put_class(header_class)

    content =
      Map.merge(collapsible.content, %{
        "role" => "region",
        "aria-labelledby" => "#{id}-header"
      })

    indicator =
      indicator_attrs
      |> Map.merge(%{"data-part" => "indicator", "aria-hidden" => "true"})
      |> put_class(indicator_class)

    panel =
      %{"data-part" => "panel"}
      |> put_class(panel_class)

    %{
      root: root,
      heading: %{"data-part" => "heading"},
      header: header,
      indicator: indicator,
      content: content,
      panel: panel
    }
  end

  defp pop_attrs(nil), do: {nil, %{}}

  defp pop_attrs(slot) when is_map(slot) do
    class = Map.get(slot, :class) || Map.get(slot, "class")
    attrs = Map.drop(slot, [:inner_block, :__slot__, :class, "class"])
    {class, attrs}
  end

  defp put_class(attrs, nil), do: attrs
  defp put_class(attrs, class), do: Map.put(attrs, "class", class)

  @doc false

  schema_attrs(:render,
    attrs: [
      %{name: :id, type: :string, required: true, doc: "Unique item DOM id."},
      %{
        name: :label,
        type: :string,
        default: nil,
        doc: "Header text used when no `:header` slot is given."
      },
      %{
        name: :expanded,
        type: :boolean,
        default: false,
        doc:
          "The server-rendered open state. Bind it to an assign to make the server the source of truth."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc: "Whether the item is disabled and skipped by keyboard navigation."
      },
      %{
        name: :heading,
        type: :string,
        default: "h3",
        values: ~w(h2 h3 h4 h5 h6 none),
        doc: "The heading level wrapped around the trigger, or `none` to omit the heading wrapper.
          Has no visual effect."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :header,
        validate_attrs: false,
        doc:
          "Custom header content. Overrides `label` when set. Attributes other than `class` are forwarded to the header button,
          so `phx-click` and `phx-value-*` work there; `class` is merged onto the button.
          The button's `id` and ARIA attributes are managed by the item."
      },
      %{
        name: :indicator,
        validate_attrs: false,
        doc:
          "A custom indicator. Omit it for the default chevron; pass an empty slot to render no indicator.
          Attributes are applied to the indicator wrapper. The wrapper is decorative and carries `aria-hidden`."
      },
      %{
        name: :panel,
        required: true,
        doc: "The collapsible panel content.",
        attrs: [
          %{
            name: :class,
            type: :any,
            doc: "Additional classes merged onto the padded panel body."
          }
        ]
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <div {@rest} {@flint_parts[:root]}>
      <%= if @heading == "none" do %>
        {header_button(assigns)}
      <% else %>
        <.dynamic_tag tag_name={@heading} {@flint_parts[:heading]}>
          {header_button(assigns)}
        </.dynamic_tag>
      <% end %>
      <div {@flint_parts[:content]}>
        <div {@flint_parts[:panel]}>{render_slot(@panel)}</div>
      </div>
    </div>
    """
  end

  defp header_button(assigns) do
    ~H"""
    <button {@flint_parts[:header]}>
      <span data-part="header">
        <%= if @header != [] do %>
          {render_slot(@header)}
        <% else %>
          {@label}
        <% end %>
      </span>
      <%= if @indicator == [] do %>
        <svg
          data-part="indicator"
          data-default
          viewBox="0 0 24 24"
          fill="none"
          aria-hidden="true"
          focusable="false"
        >
          <path
            d="m6 9 6 6 6-6"
            stroke="currentColor"
            stroke-linecap="round"
            stroke-linejoin="round"
            stroke-width="2"
          />
        </svg>
      <% else %>
        <% indicator = render_slot(@indicator) %>
        <%= if present?(indicator) do %>
          <span {@flint_parts[:indicator]}>{indicator}</span>
        <% end %>
      <% end %>
    </button>
    """
  end

  defp present?(nil), do: false

  defp present?(rendered) do
    rendered
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
    |> String.trim() != ""
  end
end
