defmodule FlintUI.Base.DropdownItem do
  @moduledoc """
  A single action or link inside a dropdown menu.

  The item renders a native `<button>` by default. Pass `href`, `navigate`, or
  `patch` to render a link instead:

      <FlintUI.Base.dropdown_item>Settings</FlintUI.Base.dropdown_item>
      <FlintUI.Base.dropdown_item navigate="/account">Account</FlintUI.Base.dropdown_item>
      <FlintUI.Base.dropdown_item href="https://example.com">Billing</FlintUI.Base.dropdown_item>
      <FlintUI.Base.dropdown_item disabled>Referrals</FlintUI.Base.dropdown_item>

  `intent` tints the item with a semantic color. Use it sparingly for a
  destructive action or a state the item confirms:

      <FlintUI.Base.dropdown_item intent="danger">Delete project</FlintUI.Base.dropdown_item>

  ## Custom content

  Set `custom` to render a non-interactive content block instead of a menu item.
  It carries no `menuitem` role, no tab stop, and no item layout or hover
  treatment, so it can hold a footer, an account summary, or other arbitrary
  content:

      <FlintUI.Base.dropdown_item custom>
        <p>Signed in as ada@example.com</p>
      </FlintUI.Base.dropdown_item>

  Do not put a `custom` item in the arrow-key sequence; its children keep their
  own semantics and are reached through normal page navigation.

  ## Accessibility

  A normal item carries `role="menuitem"` and is managed by the dropdown's
  roving focus. A disabled action item renders the native `disabled` attribute;
  a disabled link loses its destination and carries `aria-disabled="true"`.
  Disabled items are skipped by the dropdown's arrow keys.

  Use the button form for actions and the link form for navigation. A link
  keeps link semantics: `Enter` follows it and `Space` does not.

  ## Keyboard

  The dropdown owns navigation. `Enter` and `Space` activate a focused button;
  `Enter` follows a focused link. The item itself adds no shortcut.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "[data-element]",
          value: "dropdown_item",
          doc: "Identifies the component type. Shared by the button, link, and custom forms."
        },
        %{name: "[data-part]", value: "item", doc: "Identifies the item root."},
        %{
          name: "role",
          value: "menuitem",
          doc: "Exposes the item role. Absent on a `custom` item."
        },
        %{
          name: "tabindex",
          value: "-1",
          doc:
            "Set by the server and managed by the hook, which keeps the active item at `0` and the rest at `-1`.
            Absent on a `custom` item."
        },
        %{
          name: "[data-intent]",
          value: "\"neutral\" | \"info\" | \"success\" | \"warning\" | \"danger\" | \"primary\"",
          doc: "The semantic color of the item."
        },
        %{
          name: "[data-custom]",
          value: "boolean",
          doc:
            "Present when the item is a non-interactive content block. It has no menu role, tab stop, or item layout."
        },
        %{name: "[data-disabled]", value: "boolean", doc: "Present when the item is disabled."},
        %{
          name: "[data-active]",
          value: "boolean",
          doc: "Present on the item the roving focus currently owns."
        },
        %{
          name: "aria-disabled",
          value: "true",
          doc: "Present on a disabled item that has no native `disabled` state."
        },
        %{
          name: "disabled",
          value: "boolean",
          doc: "The native disabled state, rendered only on the button form."
        }
      ]
    ],
    states: [
      {"disabled",
       attr: "[data-disabled]", doc: "The item is disabled and skipped by menu navigation."},
      {"active", attr: "[data-active]", doc: "The item currently owns the roving focus."},
      {"custom", attr: "[data-custom]", doc: "The item is a non-interactive content block."}
    ]
  ]

  @intents ~w(neutral info success warning danger primary)

  @impl true
  def meta do
    %Meta{
      name: :dropdown_item,
      type: :overlay,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Enter",
        description: "Activates a focused button or follows a focused link."
      },
      %Meta.Keyboard{
        keys: "Space",
        description: "Activates a focused button. Does not activate a link."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root:
        %{
          "data-element" => "dropdown_item",
          "data-part" => "item",
          "data-intent" => assigns.intent,
          "data-custom" => assigns.custom,
          "data-disabled" => assigns.disabled
        }
        |> Map.merge(item_attrs(assigns))
    }
  end

  defp item_attrs(%{custom: true}), do: %{}

  defp item_attrs(assigns) do
    %{
      "role" => "menuitem",
      "tabindex" => "-1",
      "aria-disabled" => assigns.disabled && "true"
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :as,
        type: :string,
        default: "button",
        values: ~w(button a div),
        doc:
          "The element used for the interactive item. A link destination (`href`, `navigate`, or `patch`) always renders a link."
      },
      %{
        name: :intent,
        type: :string,
        default: "neutral",
        values: @intents,
        doc: "The semantic color of the item."
      },
      %{
        name: :custom,
        type: :boolean,
        default: false,
        doc:
          "Whether the item is a non-interactive content block. It renders a `div` with no menu role, tab stop,
          or item layout."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc:
          "Whether the item is disabled. A button renders the native `disabled` attribute; a link loses
          its destination and stays discoverable."
      },
      %{
        name: :rest,
        type: :global,
        include: ~w(href navigate patch replace method csrf_token target rel download
                hreflang referrerpolicy),
        doc:
          "Additional HTML attributes. Pass `href`, `navigate`, or `patch` to render a link instead of a button."
      }
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The item content."}
    ]
  )

  @impl true
  def render(assigns) do
    cond do
      assigns.custom ->
        assigns = assign(assigns, :rest, drop_navigation(assigns.rest))

        ~H"""
        <div {@rest} {@flint_parts[:root]}>
          {render_slot(@inner_block)}
        </div>
        """

      navigation?(assigns) && navigable?(assigns) ->
        ~H"""
        <.link {@rest} {@flint_parts[:root]}>
          {render_slot(@inner_block)}
        </.link>
        """

      navigation?(assigns) ->
        assigns = assign(assigns, :rest, drop_navigation(assigns.rest))

        ~H"""
        <a {@rest} {@flint_parts[:root]}>
          {render_slot(@inner_block)}
        </a>
        """

      assigns.as == "a" ->
        ~H"""
        <a {@rest} {@flint_parts[:root]}>
          {render_slot(@inner_block)}
        </a>
        """

      assigns.as == "div" ->
        ~H"""
        <div {@rest} {@flint_parts[:root]}>
          {render_slot(@inner_block)}
        </div>
        """

      true ->
        ~H"""
        <button {@rest} type="button" disabled={@disabled} {@flint_parts[:root]}>
          {render_slot(@inner_block)}
        </button>
        """
    end
  end

  defp navigation?(assigns) do
    Enum.any?([:href, :navigate, :patch], &present?(Map.get(assigns.rest, &1)))
  end

  # A disabled item must not navigate, so the link form drops its destination.
  # The hook also blocks activation on a disabled item.
  defp navigable?(assigns), do: not assigns.disabled

  defp present?(value), do: value not in [nil, false, ""]

  defp drop_navigation(rest) do
    Map.drop(rest, [
      :href,
      :navigate,
      :patch,
      :replace,
      :method,
      :csrf_token,
      :target,
      :rel,
      :download,
      :hreflang,
      :referrerpolicy
    ])
  end
end
