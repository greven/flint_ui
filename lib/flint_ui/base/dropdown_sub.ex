defmodule FlintUI.Base.DropdownSub do
  @moduledoc """
  A menu item that opens a submenu.

  Point `menu` at the `id` of a `:submenu` slot declared on the surrounding
  [dropdown](`FlintUI.Base.Dropdown`):

      <FlintUI.Base.dropdown label="Actions">
        <FlintUI.Base.dropdown_item>Settings</FlintUI.Base.dropdown_item>
        <:submenu id="more">
          <FlintUI.Base.dropdown_item>Documentation</FlintUI.Base.dropdown_item>
          <FlintUI.Base.dropdown_item>Changelog</FlintUI.Base.dropdown_item>
        </:submenu>
        <FlintUI.Base.dropdown_sub menu="more">More</FlintUI.Base.dropdown_sub>
      </FlintUI.Base.dropdown>

  The submenu opens to the right of the item, flips when it does not fit, and is
  managed by the dropdown's hook. A submenu can contain items, groups, headers,
  and separators.

  ## Hover

  The submenu opens on hover by default, like a desktop menu; set
  `open_on_hover={false}` to require a click, `Enter`, `Space`, or `ArrowRight`.
  The dropdown's `open_delay` sets how long the pointer must rest before a
  hovered submenu opens, so brushing past the trigger does not open it. Hover
  opening never moves focus. A click focuses the submenu and pins it open.

  Hovering another item in the parent menu closes a submenu that was opened by
  hover. The gap between the trigger and the submenu is part of the path: the
  hook tracks a short corridor from the trigger to the submenu, so a pointer
  travelling toward it — even diagonally across another row — keeps the submenu
  open, and leaving that corridor closes it.

  ## Accessibility

  The trigger is a `role="menuitem"` with `aria-haspopup="menu"`,
  `aria-expanded`, and `aria-controls` pointing at the submenu. The submenu is a
  `role="menu"` labelled by the trigger. A disabled submenu trigger is skipped
  by the dropdown's arrow keys.

  ## Keyboard

  - `Enter` / `Space` - opens the submenu and focuses its first item.
  - `ArrowRight` - opens the submenu.
  - `ArrowLeft` - closes the submenu and returns focus to this trigger.
  - `Escape` - closes the submenu, or the whole menu when it is already closed.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "id",
          value: "string",
          doc: "Derived from the referenced menu id; labels the submenu."
        },
        %{
          name: "type",
          value: "button",
          doc: "Prevents the trigger from submitting an enclosing form."
        },
        %{name: "[data-element]", value: "dropdown_sub", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "submenu-trigger", doc: "Identifies the submenu trigger."},
        %{name: "[data-menu]", value: "string", doc: "The submenu DOM id the trigger opens."},
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when the trigger is disabled."
        },
        %{
          name: "[data-open-on-hover]",
          value: "boolean",
          doc: "Present when the submenu may open on hover."
        },
        %{name: "role", value: "menuitem", doc: "Exposes the trigger as a menu item."},
        %{
          name: "tabindex",
          value: "-1",
          doc:
            "Set by the server and managed by the hook, which keeps the active item at `0` and the rest at `-1`."
        },
        %{
          name: "aria-haspopup",
          value: "menu",
          doc: "Tells assistive technology that the item opens a menu."
        },
        %{name: "aria-expanded", value: "true | false", doc: "Whether the submenu is open."},
        %{name: "aria-controls", value: "string", doc: "The submenu DOM id."},
        %{name: "aria-disabled", value: "true", doc: "Present when the trigger is disabled."},
        %{
          name: "disabled",
          value: "boolean",
          doc: "The native disabled state for a disabled trigger."
        }
      ],
      indicator: [
        %{
          name: "[data-part]",
          value: "submenu-indicator",
          doc: "The trailing chevron that marks a submenu."
        },
        %{name: "aria-hidden", value: "true", doc: "The chevron is decorative."}
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :dropdown_sub,
      type: :overlay,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root: %{
        "id" => "#{assigns.menu}-trigger",
        "type" => "button",
        "data-element" => "dropdown_sub",
        "data-part" => "submenu-trigger",
        "data-menu" => assigns.menu,
        "data-disabled" => assigns.disabled,
        "data-open-on-hover" => assigns.open_on_hover,
        "role" => "menuitem",
        "tabindex" => "-1",
        "aria-haspopup" => "menu",
        "aria-expanded" => "false",
        "aria-controls" => assigns.menu,
        "aria-disabled" => assigns.disabled && "true"
      },
      indicator: %{
        "data-part" => "submenu-indicator",
        "aria-hidden" => "true"
      }
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :menu,
        type: :string,
        required: true,
        doc: "The DOM id of the `:submenu` slot this item opens."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc: "Whether the trigger is disabled and skipped by menu navigation."
      },
      %{
        name: :open_on_hover,
        type: :boolean,
        default: true,
        doc:
          "Whether the submenu opens when the pointer rests on its trigger. Uses the dropdown's `open_delay`.
          When `false`, it opens only on click, `Enter`, `Space`, or `ArrowRight`."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The submenu trigger label."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <button {@rest} disabled={@disabled} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
      <span {@flint_parts[:indicator]}>
        <svg viewBox="0 0 24 24" fill="none" focusable="false">
          <path
            d="m9 6 6 6-6 6"
            stroke="currentColor"
            stroke-linecap="round"
            stroke-linejoin="round"
            stroke-width="2"
          />
        </svg>
      </span>
    </button>
    """
  end
end
