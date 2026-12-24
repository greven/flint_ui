defmodule FlintUI.Base.Navbar do
  @moduledoc """
  A left-to-right navigation landmark for the primary links in an app or site.

  The root is a `nav` landmark wrapped around an unordered list:

      <FlintUI.Base.navbar label="Primary">
        <FlintUI.Base.navbar_item navigate="/">Home</FlintUI.Base.navbar_item>
        <FlintUI.Base.navbar_item navigate="/projects" active>Projects</FlintUI.Base.navbar_item>
        <FlintUI.Base.navbar_item navigate="/team">Team</FlintUI.Base.navbar_item>
      </FlintUI.Base.navbar>

  Use `navbar_item` for a link and `navbar_menu` when an item opens a menu of
  links. A navbar is the horizontal counterpart to `FlintUI.Base.navlist`, which
  stacks links vertically and supports groups.

  Mark the page being viewed with `active` on exactly one item. Active items
  carry `aria-current="page"` in addition to the visual state.

  ## Overflow

  Set `scrollable` when the items can be wider than the container. The list
  scrolls horizontally instead of overflowing, and the hook scrolls the active
  item into view. Set `fadable` to add a fade at the edge that still has hidden
  items; it also makes the list scrollable.

  ## Disabled

  Set `disabled` on an item to render it as non-focusable text with
  `aria-disabled="true"`, even when it has a destination. Set `disabled` on the
  navbar to make the whole landmark inert: its links and menus cannot be
  focused, clicked, or reached by assistive technology.

  ## Accessibility

  The root is a native `nav` element. Give it a unique accessible name with
  `label`; the default `"Primary"` is appropriate for the site's main
  navigation, but a page with more than one navbar needs distinct labels.

  The list is a native `ul`, so assistive technology announces the number of
  navigation links. Items keep their native link semantics. A disabled item is
  plain text, not a link, so it cannot be followed by keyboard or pointer.
  Icons are decorative; give an icon-only item an `aria-label`.

  ## Keyboard

  - `Tab` / `Shift+Tab` - move between nav items and into an open menu.
  - `ArrowRight` / `ArrowLeft` - move focus between the top-level items and
    menu triggers. The active item is not selected; navigation stays a link
    list. `loop` controls whether focus wraps at the ends.
  - `Home` / `End` - move focus to the first or last enabled top-level item.
  - `Enter` - follows a focused link or toggles a focused menu trigger.
  - `Space` - toggles a focused menu trigger. Does not follow a link.
  - `Escape` - closes an open menu and returns focus to its trigger.
  """

  use FlintUI.Component

  use FlintUI.Behavior, hook: "FlintUI.Navbar"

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
          value: "FlintUI.Navbar",
          doc: "The navbar hook that dismisses open menus and keeps one menu open."
        },
        %{name: "[data-element]", value: "navbar", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the navigation landmark."},
        %{
          name: "[data-loop]",
          value: "\"true\" | \"false\"",
          doc: "Whether arrow-key navigation wraps at the ends."
        },
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when the whole navbar is disabled."
        },
        %{
          name: "[data-scrollable]",
          value: "boolean",
          doc: "Present when the list scrolls horizontally on overflow."
        },
        %{
          name: "[data-fadable]",
          value: "boolean",
          doc: "Present when the list fades at the edge with hidden items."
        },
        %{
          name: "inert",
          value: "boolean",
          doc: "Present when the navbar is disabled, removing its links and menus from
            interaction and the accessibility tree."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name of the navigation landmark."
        }
      ],
      list: [
        %{
          name: "[data-part]",
          value: "list",
          doc: "Identifies the unordered list that holds the nav items."
        },
        %{
          name: "[data-fade-start]",
          value: "boolean",
          doc: "Set by the hook when `fadable` is set and the list can scroll toward the start."
        },
        %{
          name: "[data-fade-end]",
          value: "boolean",
          doc: "Set by the hook when `fadable` is set and the list can scroll toward the end."
        }
      ]
    ],
    states: [
      {"disabled", attr: "[data-disabled]", doc: "The whole navbar is disabled and inert."},
      {"fade-start",
       attr: "[data-fade-start]", part: :list, doc: "The list can scroll toward its start edge."},
      {"fade-end",
       attr: "[data-fade-end]", part: :list, doc: "The list can scroll toward its end edge."}
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :navbar,
      type: :navigation,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab / Shift+Tab",
        description: "Moves between nav items and into an open menu."
      },
      %Meta.Keyboard{
        keys: "ArrowRight / ArrowLeft",
        description:
          "Moves focus between the top-level items and menu triggers. Wraps at the ends when `loop` is set."
      },
      %Meta.Keyboard{
        keys: "Home / End",
        description: "Moves focus to the first or last enabled top-level item."
      },
      %Meta.Keyboard{
        keys: "Enter",
        description: "Follows a focused link or toggles a focused menu trigger."
      },
      %Meta.Keyboard{
        keys: "Space",
        description: "Toggles a focused menu trigger. Does not follow a link."
      },
      %Meta.Keyboard{
        keys: "Escape",
        description: "Closes an open menu and returns focus to its trigger."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root: %{
        "id" => assigns.id || FlintUI.API.use_id("fl-navbar"),
        "phx-hook" => hook_name(),
        "data-element" => "navbar",
        "data-part" => "root",
        "data-loop" => to_string(assigns.loop),
        "data-disabled" => assigns.disabled,
        "data-scrollable" => assigns.scrollable,
        "data-fadable" => assigns.fadable,
        "inert" => assigns.disabled,
        "aria-label" => assigns.label
      },
      list: %{"data-part" => "list"}
    }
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
        default: "Primary",
        doc: "The accessible name of the navigation landmark. Keep the default unless the page
          carries more than one navbar."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc:
          "Whether the whole navbar is disabled. A disabled navbar is inert: its links and menus cannot
          be focused, clicked, or reached by assistive technology."
      },
      %{
        name: :fadable,
        type: :boolean,
        default: false,
        doc:
          "Whether the list fades at the edge that still has hidden items. It also makes the list
          scrollable, so use it with a bounded width."
      },
      %{
        name: :loop,
        type: :boolean,
        default: true,
        doc:
          "Whether arrow-key navigation wraps from the last top-level item to the first and back."
      },
      %{
        name: :scrollable,
        type: :boolean,
        default: false,
        doc: "Whether the list scrolls horizontally when its items overflow.
          The hook keeps the active item in view."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The navbar items and menus."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <nav {@rest} {@flint_parts[:root]}>
      <ul {@flint_parts[:list]}>
        {render_slot(@inner_block)}
      </ul>
    </nav>
    """
  end
end
