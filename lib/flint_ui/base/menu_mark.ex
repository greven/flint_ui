defmodule FlintUI.Base.MenuMark do
  @moduledoc """
  Renders a hamburger mark that morphs into a close mark.

  The mark is decorative geometry for a control that opens and closes a panel.
  Put it inside the button that owns the state and keep the accessible name and
  `aria-expanded` on that button:

      <button type="button" aria-expanded={...} aria-controls="nav" aria-label="Menu">
        <.menu_mark />
      </button>

  The mark has three rounded bars, each exactly two units tall. They sit on a
  16×12 grid, so every bar renders at the same thickness at the default size.
  The styled wrapper animates it: the top and bottom bars fold into an X and
  the middle bar fades while the nearest ancestor carries `data-state="open"`
  or `aria-expanded="true"` (the standard toggle-button state, set by drawer
  and collapsible hooks). The mark itself stays stateless, so it works inside
  a header, a drawer, a collapsible, or any wrapper that publishes that state:

      <div data-state="open">
        <.menu_mark />
      </div>

      <button aria-expanded="true" aria-controls="nav" aria-label="Menu">
        <.menu_mark />
      </button>

  The styled wrapper also reads `--fl-menu-mark-size` for the box; the default
  is the shared control icon size.

  ## Accessibility

  The mark is always `aria-hidden="true"`: it carries no text, no role, and no
  accessible name. The parent button owns the name, the expanded state, and the
  panel relationship.

  ## Keyboard

  The mark is not interactive and adds no keyboard behavior.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "menu_mark", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "Identifies the mark root. A composing component may set its own part name."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The mark is decorative; the parent control owns the accessible name."
        }
      ],
      bar: [
        %{
          name: "[data-part]",
          value: "bar",
          doc: "One of the three bars. All three share the same height."
        },
        %{name: "height", value: "2", doc: "The bar thickness in the mark's 16×12 grid."}
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :menu_mark,
      type: :helper,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "menu_mark",
        "data-part" => "root",
        "aria-hidden" => "true"
      },
      bar: %{"data-part" => "bar"}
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
    <span {@rest} {@flint_parts[:root]}>
      <svg viewBox="0 0 16 12" width="16" height="12" fill="none" focusable="false">
        <rect {@flint_parts[:bar]} x="0" y="0" width="16" height="2" rx="1" fill="currentColor" />
        <rect {@flint_parts[:bar]} x="0" y="5" width="16" height="2" rx="1" fill="currentColor" />
        <rect {@flint_parts[:bar]} x="0" y="10" width="16" height="2" rx="1" fill="currentColor" />
      </svg>
    </span>
    """
  end
end
