defmodule FlintUI.Base.NavlistGroup do
  @moduledoc """
  A labelled section of a `FlintUI.Base.navlist`, with optional collapsible children.

  A group has a header and a nested list of `navlist_item` components:

      <FlintUI.Base.navlist label="Documentation">
        <FlintUI.Base.navlist_group label="Overview" icon="lucide-book-open">
          <FlintUI.Base.navlist_item navigate="/docs">Introduction</FlintUI.Base.navlist_item>
          <FlintUI.Base.navlist_item navigate="/docs/install">Installation</FlintUI.Base.navlist_item>
        </FlintUI.Base.navlist_group>
      </FlintUI.Base.navlist>

  Set `collapsible` (the default) for a group that opens and closes. Set
  `collapsible={false}` for a static section label whose items are always
  visible. That covers both the plain section headings and the expandable
  branches in a documentation sidebar.

  The styled layer draws a rail beside the nested list. It does not add a
  per-item arrow; the header keeps a default disclosure chevron, which the
  `:indicator` slot can replace or remove.

  Put a trailing control in the `:action` slot. The action renders beside the
  header button rather than inside it, so a kebab menu or an add button stays a
  valid interactive element even when the group is collapsible.

  ## Accessibility

  A collapsible header is a native button with `aria-expanded` and
  `aria-controls`; the nested list is the controlled region. A static header is
  a non-interactive element, so it adds no tab stop and no ARIA state.

  The group is a list item inside the navlist's `ul`, and its children form a
  nested `ul`, so the list structure and count stay available to assistive
  technology.

  ## Keyboard

  - `Enter` / `Space` - toggles a collapsible header.
  - `Tab` - moves through the header and the visible links.
  - A static header is not focusable.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "id",
          value: "string",
          doc: "Unique component DOM id. Generated when `id` is omitted."
        },
        %{
          name: "phx-hook",
          value: "FlintUI.Collapsible",
          doc: "The collapsible hook, present only when the group is collapsible."
        },
        %{name: "[data-element]", value: "navlist_group", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "group", doc: "Identifies the group root."},
        %{
          name: "[data-collapsible]",
          value: "boolean",
          doc: "Present when the group can be opened and closed."
        },
        %{
          name: "[data-static]",
          value: "boolean",
          doc: "Present when the group is a static header that cannot be collapsed."
        },
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state, present only on a collapsible group."
        }
      ],
      row: [
        %{
          name: "[data-part]",
          value: "row",
          doc: "The header row that holds the group header and its action."
        }
      ],
      header: [
        %{
          name: "[data-part]",
          value: "header",
          doc: "Identifies the non-interactive header of a static group."
        }
      ],
      trigger: [
        %{name: "id", value: "string", doc: "Derived from the root id; labels the nested list."},
        %{
          name: "type",
          value: "button",
          doc: "Prevents the header from submitting an enclosing form."
        },
        %{
          name: "[data-part]",
          value: "trigger",
          doc: "Identifies the collapsible group header button."
        },
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state."
        },
        %{name: "aria-expanded", value: "true | false", doc: "Whether the group is open."},
        %{
          name: "aria-disabled",
          value: "false",
          doc: "Always `false`: a group header is never disabled."
        },
        %{
          name: "aria-controls",
          value: "string",
          doc: "The ID of the nested list's content wrapper."
        }
      ],
      indicator: [
        %{
          name: "[data-part]",
          value: "indicator",
          doc:
            "The default chevron, or a custom indicator wrapper. Rendered only on a collapsible group."
        },
        %{
          name: "[data-default]",
          value: "boolean",
          doc: "Present on the default chevron, which rotates when the group is open."
        },
        %{name: "aria-hidden", value: "true", doc: "The indicator is decorative."}
      ],
      action: [
        %{
          name: "[data-part]",
          value: "action",
          doc: "The trailing action region beside the group header."
        }
      ],
      content: [
        %{
          name: "id",
          value: "string",
          doc: "Derived from the root id on a collapsible group; the element the header controls."
        },
        %{name: "hidden", value: "boolean", doc: "Present while a collapsible group is closed."},
        %{
          name: "[data-part]",
          value: "content",
          doc: "Identifies the wrapper around the nested list."
        },
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state, present only on a collapsible group."
        }
      ],
      list: [
        %{
          name: "[data-part]",
          value: "list",
          doc: "Identifies the nested unordered list of navlist items."
        }
      ]
    ],
    states: [
      {"open", attr: "[data-state]", value: "open", doc: "The collapsible group is expanded."},
      {"closed",
       attr: "[data-state]", value: "closed", doc: "The collapsible group is collapsed."}
    ]
  ]

  alias FlintUI.Base.Collapsible

  @impl true
  def meta do
    %Meta{
      name: :navlist_group,
      type: :navigation,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{keys: "Enter", description: "Toggles a collapsible group header."},
      %Meta.Keyboard{keys: "Space", description: "Toggles a collapsible group header."},
      %Meta.Keyboard{
        keys: "Tab",
        description: "Moves through the header and the visible links."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    id = assigns.id || FlintUI.API.use_id("fl-navlist-group")

    if assigns.collapsible do
      collapsible =
        Collapsible.build_attrs(%{
          id: id,
          open: assigns.open,
          disabled: false,
          hidden_until_found: false,
          on_open: nil,
          on_close: nil,
          on_toggle: nil
        })

      root =
        collapsible.root
        |> Map.merge(%{
          "data-element" => "navlist_group",
          "data-part" => "group",
          "data-collapsible" => true
        })

      indicator =
        %{"data-part" => "indicator", "aria-hidden" => "true"}
        |> Map.merge(indicator_attrs(Map.get(assigns, :indicator, [])))

      %{
        root: root,
        row: %{"data-part" => "row"},
        trigger: Map.put(collapsible.trigger, "data-part", "trigger"),
        indicator: indicator,
        action: %{"data-part" => "action"},
        content: Map.put(collapsible.content, "data-part", "content"),
        list: %{"data-part" => "list"}
      }
    else
      %{
        root: %{
          "id" => id,
          "data-element" => "navlist_group",
          "data-part" => "group",
          "data-static" => true
        },
        row: %{"data-part" => "row"},
        header: %{"data-part" => "header"},
        action: %{"data-part" => "action"},
        content: %{"data-part" => "content"},
        list: %{"data-part" => "list"}
      }
    end
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :id,
        type: :string,
        default: nil,
        doc: "Unique component DOM id. Generated when omitted."
      },
      %{
        name: :label,
        type: :string,
        default: nil,
        doc: "The header text. Provide a label, or use the leading/trailing slots with an
          accessible name on the root."
      },
      %{
        name: :collapsible,
        type: :boolean,
        default: true,
        doc: "Whether the group can be opened and closed. Set it to false for a static section
          header whose items are always visible."
      },
      %{
        name: :open,
        type: :boolean,
        default: false,
        doc:
          "The server-rendered open state of a collapsible group. Ignored when `collapsible` is false."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The group links: `navlist_item` components."},
      %{
        name: :leading,
        validate_attrs: false,
        doc: "Optional content rendered before the header label."
      },
      %{
        name: :trailing,
        validate_attrs: false,
        doc: "Optional content rendered after the header label."
      },
      %{
        name: :action,
        doc: "An optional control beside the header, such as a kebab menu or an add button.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the action region."}]
      },
      %{
        name: :indicator,
        validate_attrs: false,
        doc:
          "A custom indicator. Omit it for the default chevron; pass an empty slot to render no indicator.
          Only rendered on a collapsible group. Attributes are applied to the indicator wrapper.
          The wrapper is decorative and carries `aria-hidden`."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <li {@rest} {@flint_parts[:root]}>
      <div {@flint_parts[:row]}>
        <%= if @collapsible do %>
          <button {@flint_parts[:trigger]}>
            {render_slot(@leading)}
            {@label}
            {render_slot(@trailing)}
            <%= if @indicator == [] do %>
              <svg
                {@flint_parts[:indicator]}
                data-default
                viewBox="0 0 24 24"
                fill="none"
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
        <% else %>
          <div {@flint_parts[:header]}>
            {render_slot(@leading)}
            {@label}
            {render_slot(@trailing)}
          </div>
        <% end %>

        <div :if={@action != []} {@flint_parts[:action]} class={action_class(@action)}>
          {render_slot(@action)}
        </div>
      </div>

      <div {@flint_parts[:content]}>
        <ul {@flint_parts[:list]}>{render_slot(@inner_block)}</ul>
      </div>
    </li>
    """
  end

  defp action_class([entry | _]), do: Map.get(entry, :class)
  defp action_class(_), do: nil

  defp present?(nil), do: false

  defp present?(rendered) do
    rendered
    |> Phoenix.HTML.Safe.to_iodata()
    |> IO.iodata_to_binary()
    |> String.trim() != ""
  end

  defp indicator_attrs(slots) do
    case List.first(slots) do
      nil ->
        %{}

      slot ->
        class = Map.get(slot, :class) || Map.get(slot, "class")

        slot
        |> Map.drop([:inner_block, :__slot__, :class, "class"])
        |> Map.new(fn {key, value} -> {to_string(key), value} end)
        |> then(fn attrs -> if class, do: Map.put(attrs, "class", class), else: attrs end)
    end
  end
end
