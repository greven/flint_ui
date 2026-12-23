defmodule FlintUI.Base.Drawer do
  @moduledoc """
  An edge-anchored panel that slides over the page or sits in the layout.

  A drawer is a panel attached to one edge of the viewport. Use it for
  navigation, filters, or a secondary task. With `modal` (the default) it
  behaves like a dialog: the page behind it is inert, focus stays inside, and
  `Escape` or the backdrop closes it. Set `modal={false}` for a non-blocking
  panel without a scrim.

  The drawer is a native `<dialog>`, so an open overlay and a modal share the
  browser's top-layer stack: whichever opened last is on top, the dialog below
  it is inert, and focus and `Escape` belong to the topmost one. That also makes
  a sheet and a modal work together without any extra wiring.

  The same element has two modes. With `collapse="always"` it is an overlay at
  every width. With a breakpoint such as `collapse="lg"` it is an in-flow panel
  above the breakpoint and an overlay below it, so the same markup can be a
  sidebar rail on desktop and a drawer on mobile. `collapse="never"` keeps it in
  flow everywhere.

  ## Examples

  ```heex
  <FlintUI.Base.drawer id="filters" opened={@filters_open}>
    <:title>Filters</:title>
    <:description>Narrow the results.</:description>

    <FlintUI.Base.input name="query" label="Search" />

    <:footer>
      <FlintUI.Base.button phx-click={FlintUI.Base.close_drawer("filters")}>Apply</FlintUI.Base.button>
    </:footer>
  </FlintUI.Base.drawer>
  ```

  Open a drawer from anywhere with `open_drawer/2`, `close_drawer/2`, or
  `toggle_drawer/2`. A control with `data-drawer-toggle="filters"` toggles the
  same drawer without a server round trip.

  ## Drag

  `drag="dismiss"` lets the user pull a side drawer toward its edge, or a
  top/bottom drawer toward the top/bottom edge, to close it. `drag="snap"`
  works for `top` and `bottom` drawers: the panel can rest at one of
  `snap_points` (fractions of the viewport height) and snaps to the nearest one
  on release. Dragging past `close_threshold` closes it instead.

  Drag is pointer based, so it works with touch, pen, and mouse. The CSS
  transitions are disabled while the pointer is down, and reduced-motion users
  get direct manipulation without animated snapping.

  ## State

  `opened` is the initial open state and remains a server-driven input. Change
  it after mount to open or close the drawer. User interactions stay client-side
  until the server renders a different value. Set `on_open`, `on_close`,
  or `on_toggle` to push the new state to the server; the payload is a map
  with the drawer's `id` and `open`.

  ## Accessibility

  The dialog is labelled by `:title`, `aria_label`, or `aria_labelledby`, and
  described by `:description` or `aria_describedby`. A drawer that can be in
  flow (`collapse` other than `always`) renders with `role="none"`, because the
  panel is part of the page until a breakpoint makes it an overlay; the hook
  then restores dialog semantics. When it is an open modal, the root carries
  `aria-modal="true"` and the browser supplies modal dialog semantics.

  Opening with `modal` focuses the first focusable element, then the panel
  itself. Closing returns focus to the element that opened it. While a modal is
  open, the rest of the page is inert and page scroll is locked unless
  `lock_scroll` is `false`. Non-modal drawers keep the page interactive and do
  not show a scrim.

  With scripting disabled, the drawer remains in flow so its content is
  reachable. The backdrop, handle, and close button are hidden in that fallback.

  ## Keyboard

  - `Escape` - closes the drawer unless `close_on_esc` is `false`.
  - `Tab` / `Shift+Tab` - cycles inside an open modal drawer.
  - `Enter` / `Space` - activates a toggle or the built-in close button.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "id",
          value: "string",
          doc: "The stable DOM id that opens and closes the drawer by command."
        },
        %{
          name: "phx-hook",
          value: "FlintUI.Drawer",
          doc: "The JS hook that manages state, focus, drag, and dismissal."
        },
        %{name: "[data-element]", value: "drawer", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "The native dialog root. Rendered as `sidebar` when nested in a shell."
        },
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state, managed by the hook."
        },
        %{
          name: "[data-opened]",
          value: "\"true\" | \"false\"",
          doc:
            "The server-driven open input. The hook applies it on mount and whenever the value changes."
        },
        %{
          name: "[data-side]",
          value: "\"start\" | \"end\" | \"top\" | \"bottom\"",
          doc: "The viewport edge the drawer is attached to."
        },
        %{
          name: "[data-size]",
          value: "\"xs\" | \"sm\" | \"md\" | \"lg\" | \"xl\" | \"full\"",
          doc: "The drawer's inline or block size."
        },
        %{
          name: "[data-collapse]",
          value: "\"always\" | \"sm\" | \"md\" | \"lg\" | \"xl\" | \"2xl\" | \"never\"",
          doc: "The breakpoint below which the drawer becomes an overlay."
        },
        %{
          name: "[data-backdrop]",
          value: "\"dim\" | \"blur\" | \"none\"",
          doc: "The backdrop treatment."
        },
        %{
          name: "[data-inset]",
          value: "boolean",
          doc: "Present when the panel is inset from the viewport edge."
        },
        %{
          name: "[data-offset]",
          value: "number",
          doc:
            "The pixel gap between the panel and every viewport edge. Absent when `offset` is `0`."
        },
        %{
          name: "[data-modal]",
          value: "boolean",
          doc:
            "Present when the open drawer uses native modal behavior and makes the rest of the page inert."
        },
        %{
          name: "[data-drag]",
          value: "\"none\" | \"dismiss\" | \"snap\"",
          doc: "The drag gesture the panel supports."
        },
        %{
          name: "[data-dragging]",
          value: "boolean",
          doc: "Present while the pointer drags the panel, set by the hook."
        },
        %{
          name: "[data-snap-points]",
          value: "JSON array",
          doc: "Viewport-height fractions the panel can rest at when `drag=\"snap\"`."
        },
        %{
          name: "[data-close-threshold]",
          value: "number",
          doc: "The fraction of the panel that must be dragged to close it."
        },
        %{
          name: "[data-close-on-esc]",
          value: "boolean",
          doc: "Present when `Escape` closes the drawer."
        },
        %{
          name: "[data-close-on-backdrop]",
          value: "boolean",
          doc: "Present when a backdrop click closes the drawer."
        },
        %{
          name: "[data-lock-scroll]",
          value: "boolean",
          doc: "Present when scroll is locked while the drawer is open."
        },
        %{
          name: "[data-on-open]",
          value: "string",
          doc: "Server event pushed when the drawer opens."
        },
        %{
          name: "[data-on-close]",
          value: "string",
          doc: "Server event pushed when the drawer closes."
        },
        %{
          name: "[data-on-toggle]",
          value: "string",
          doc: "Server event pushed on every open or close."
        },
        %{
          name: "role",
          value: "\"none\" in flow",
          doc:
            "The native dialog supplies dialog semantics in overlay mode. In flow the root uses `role=\"none\"` because it is part of the page."
        },
        %{name: "aria-modal", value: "true", doc: "Applied while the drawer is an open modal."},
        %{
          name: "aria-label",
          value: "string",
          doc: "An explicit accessible name from `aria_label`."
        },
        %{
          name: "aria-labelledby",
          value: "string",
          doc:
            "An explicit name from `aria_labelledby`, or the generated title id when a title slot is present."
        },
        %{
          name: "aria-describedby",
          value: "string",
          doc:
            "An explicit description from `aria_describedby`, or the generated description id when a description slot is present."
        }
      ],
      backdrop: [
        %{name: "[data-part]", value: "backdrop", doc: "The scrim behind an open modal drawer."},
        %{name: "aria-hidden", value: "true", doc: "The scrim is decorative."}
      ],
      panel: [
        %{
          name: "id",
          value: "string",
          doc: "The panel id, derived from the root id."
        },
        %{
          name: "[data-part]",
          value: "panel",
          doc: "The sliding surface. It is focusable as a fallback."
        },
        %{
          name: "tabindex",
          value: "-1",
          doc: "Lets the panel receive focus when it has no focusable content."
        }
      ],
      handle: [
        %{
          name: "[data-part]",
          value: "handle",
          doc: "The grab handle for a top or bottom drawer with drag enabled."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The handle is decorative; the panel handles pointer gestures."
        }
      ],
      header: [
        %{
          name: "[data-part]",
          value: "header",
          doc: "The header region around the title and description."
        },
        %{
          name: "class",
          value: "string",
          doc: "Additional classes from the `:header` slot's `class` attribute."
        }
      ],
      title: [
        %{name: "[data-part]", value: "title", doc: "The drawer heading."},
        %{
          name: "id",
          value: "string",
          doc: "The heading id, used as the drawer's `aria-labelledby`."
        }
      ],
      description: [
        %{name: "[data-part]", value: "description", doc: "Supporting text under the title."},
        %{
          name: "id",
          value: "string",
          doc: "The description id, used as the drawer's `aria-describedby`."
        }
      ],
      close: [
        %{
          name: "[data-element]",
          value: "close_button",
          doc: "The built-in close control, rendered by `FlintUI.Base.close_button`."
        },
        %{
          name: "[data-part]",
          value: "close",
          doc:
            "The drawer's part on the nested close button. The close button keeps its own `data-element` and accessible name."
        },
        %{
          name: "phx-click",
          value: "Phoenix.LiveView.JS",
          doc: "Dispatches the `close` command to the closest drawer."
        }
      ],
      body: [
        %{name: "[data-part]", value: "body", doc: "The scrollable content region."}
      ],
      footer: [
        %{
          name: "[data-part]",
          value: "footer",
          doc: "The optional footer region."
        },
        %{
          name: "class",
          value: "string",
          doc: "Additional classes from the `:footer` slot's `class` attribute."
        }
      ]
    ],
    states: [
      {"open", attr: "[data-state]", value: "open", doc: "The drawer is open."},
      {"closed", attr: "[data-state]", value: "closed", doc: "The drawer is closed."},
      {"dragging", attr: "[data-dragging]", doc: "The pointer is dragging the panel."}
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :drawer,
      type: :overlay,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Escape",
        description:
          "Closes the drawer and returns focus to the element that opened it, unless `close_on_esc` is `false`."
      },
      %Meta.Keyboard{
        keys: "Tab | Shift+Tab",
        description: "Cycles inside an open modal drawer."
      },
      %Meta.Keyboard{
        keys: "Enter / Space",
        description: "Activates a toggle or the built-in close button."
      }
    ]
  end

  @impl true
  def commands do
    [
      %Meta.Command{
        name: "open",
        doc: "Opens the drawer.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "close",
        doc: "Closes the drawer.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "toggle",
        doc: "Toggles the drawer.",
        result: "`open` boolean state."
      }
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "fl:drawer:change",
        source: :client,
        doc:
          "Dispatched on the drawer root whenever the open state changes. Bubbles up the DOM. The event `detail` is a map with a `state` key (`\"open\"` or `\"closed\"`)."
      },
      %Meta.Event{
        name: "fl:drawer:snap",
        source: :client,
        doc:
          "Dispatched when a snapping drawer settles at a new point. The event `detail` is a map with a `snapPoint` key."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    id = assigns.id
    title_id = "#{id}-title"
    description_id = "#{id}-description"
    title? = slot_present?(assigns, :title)
    description? = slot_present?(assigns, :description)
    modal? = assigns.modal and assigns.opened and assigns.collapse == "always"

    labelledby =
      assigns.aria_labelledby ||
        if(is_nil(assigns.aria_label) and title?, do: title_id, else: nil)

    describedby =
      assigns.aria_describedby || if(description?, do: description_id, else: nil)

    %{
      root:
        %{
          "id" => id,
          "phx-hook" => "FlintUI.Drawer",
          "data-element" => "drawer",
          "data-part" => "root",
          "data-state" => if(assigns.opened, do: "open", else: "closed"),
          "data-opened" => to_string(assigns.opened),
          "data-side" => assigns.side,
          "data-size" => assigns.size,
          "data-collapse" => assigns.collapse,
          "data-backdrop" => assigns.backdrop,
          "data-inset" => assigns.inset,
          "data-offset" => if(assigns.offset > 0, do: to_string(assigns.offset), else: nil),
          "data-modal" => assigns.modal,
          "data-drag" => assigns.drag,
          "data-snap-points" => JSON.encode!(assigns.snap_points),
          "data-close-threshold" => to_string(assigns.close_threshold),
          "data-close-on-esc" => assigns.close_on_esc,
          "data-close-on-backdrop" => assigns.close_on_backdrop,
          "data-lock-scroll" => assigns.lock_scroll,
          "data-on-open" => assigns.on_open,
          "data-on-close" => assigns.on_close,
          "data-on-toggle" => assigns.on_toggle,
          "role" => if(assigns.collapse == "always", do: nil, else: "none"),
          "aria-modal" => modal? && "true",
          "aria-label" => assigns.aria_label,
          "aria-labelledby" => labelledby,
          "aria-describedby" => describedby
        }
        |> drop_nil(),
      backdrop: %{"data-part" => "backdrop", "aria-hidden" => "true"},
      panel: %{
        "id" => "#{id}-panel",
        "data-part" => "panel",
        "tabindex" => "-1"
      },
      handle: %{"data-part" => "handle", "aria-hidden" => "true"},
      header: %{"data-part" => "header"},
      title: %{"data-part" => "title", "id" => title_id},
      description: %{"data-part" => "description", "id" => description_id},
      close: %{
        "data-part" => "close",
        "phx-click" => close_click()
      },
      body: %{"data-part" => "body"},
      footer: %{"data-part" => "footer"}
    }
  end

  defp drop_nil(attrs) do
    attrs
    |> Enum.reject(fn {_key, value} -> is_nil(value) or value == false end)
    |> Map.new()
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :id,
        type: :string,
        required: true,
        doc: "The stable DOM id. It is used by `open_drawer/2`, toggles, and the server events."
      },
      %{
        name: :opened,
        type: :boolean,
        default: false,
        doc:
          "The initial open state. Changing it after mount opens or closes the drawer, so the server can drive it too."
      },
      %{
        name: :side,
        type: :string,
        values: ~w(start end top bottom),
        default: "end",
        doc: "The viewport edge the drawer is attached to."
      },
      %{
        name: :size,
        type: :string,
        values: ~w(xs sm md lg xl full),
        default: "md",
        doc: "The panel size. `full` fills the viewport axis."
      },
      %{
        name: :collapse,
        type: :string,
        values: ~w(always sm md lg xl 2xl never),
        default: "always",
        doc:
          "The breakpoint below which the drawer overlays the page. `always` overlays at every width; `never` stays in flow at every width."
      },
      %{
        name: :backdrop,
        type: :string,
        values: ~w(dim blur none),
        default: "dim",
        doc:
          "The backdrop treatment. `dim` darkens the page, `blur` adds a blur filter, and `none` leaves it visible."
      },
      %{
        name: :inset,
        type: :boolean,
        default: false,
        doc:
          "Whether the panel is inset from the viewport edge with a gutter and rounded corners."
      },
      %{
        name: :offset,
        type: :integer,
        default: 0,
        doc:
          "The extra gap in pixels between the panel and every viewport edge. `0` adds no extra gap. `inset` supplies a token-based gutter and rounded corners; a positive `offset` overrides that gutter when both are set."
      },
      %{
        name: :modal,
        type: :boolean,
        default: true,
        doc:
          "Whether an open drawer traps focus, makes the page inert, locks scroll, and shows the scrim. Set it to `false` for a non-blocking panel with no backdrop."
      },
      %{
        name: :show_close,
        type: :boolean,
        default: true,
        doc: "Whether to render the built-in close button."
      },
      %{
        name: :show_handle,
        type: :boolean,
        default: true,
        doc:
          "Whether to render the grab handle on a top or bottom drawer. Hide it to drag from the header instead."
      },
      %{
        name: :close_label,
        type: :string,
        default: "Close",
        doc: "The accessible name for the built-in close button."
      },
      %{
        name: :close_on_esc,
        type: :boolean,
        default: true,
        doc: "Whether pressing `Escape` closes the drawer."
      },
      %{
        name: :close_on_backdrop,
        type: :boolean,
        default: true,
        doc: "Whether clicking the backdrop closes the drawer."
      },
      %{
        name: :lock_scroll,
        type: :boolean,
        default: true,
        doc:
          "Whether to lock scroll while the drawer is open. Set it to `false` when the drawer lives in a scrolling region that must keep scrolling."
      },
      %{
        name: :drag,
        type: :string,
        values: ~w(none dismiss snap),
        default: "dismiss",
        doc:
          "The drag gesture. `dismiss` closes toward the attached edge, and `snap` adds viewport-height snap points for top and bottom drawers."
      },
      %{
        name: :snap_points,
        type: :list,
        default: [0.2, 0.4, 0.6, 0.8, 1.0],
        doc:
          "Viewport-height fractions a snapping top or bottom drawer can rest at, from least to most visible."
      },
      %{
        name: :close_threshold,
        type: :float,
        default: 0.25,
        doc: "The fraction of the panel that must be dragged away to close it."
      },
      %{
        name: :on_open,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when the drawer opens. The payload is a map with `id` and `open`."
      },
      %{
        name: :on_close,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when the drawer closes. The payload is a map with `id` and `open`."
      },
      %{
        name: :on_toggle,
        type: :string,
        default: nil,
        doc:
          "The server event pushed on every open or close. The payload is a map with `id` and `open`."
      },
      %{
        name: :aria_label,
        type: :string,
        default: nil,
        doc:
          "An accessible name for the drawer dialog, applied as `aria-label`. Use it when the title slot is not a good name. It suppresses the generated title reference."
      },
      %{
        name: :aria_labelledby,
        type: :string,
        default: nil,
        doc:
          "The DOM id of an element that names the drawer dialog, applied as `aria-labelledby`. Takes precedence over the generated title id."
      },
      %{
        name: :aria_describedby,
        type: :string,
        default: nil,
        doc:
          "The DOM id of an element that describes the drawer dialog, applied as `aria-describedby`. Takes precedence over the generated description id."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :header,
        doc: "Content above the title, such as a toolbar or eyebrow.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the header region."}]
      },
      %{name: :title, doc: "The drawer heading. It renders as an `h2` and names the panel."},
      %{
        name: :description,
        doc: "Supporting text rendered under the title. It becomes the panel's description."
      },
      %{name: :inner_block, doc: "The drawer body."},
      %{
        name: :footer,
        doc: "Actions rendered in the footer region.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the footer region."}]
      },
      %{
        name: :close,
        doc:
          "Content for the close button. The styled wrapper supplies a close icon; the unstyled base falls back to a multiplication glyph."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <% handle? = @show_handle and @drag != "none" and @side in ["top", "bottom"] %>
    <% header? = @header != [] or @title != [] or @description != [] %>
    <dialog {@rest} {@flint_parts[:root]}>
      <div {@flint_parts[:backdrop]}></div>

      <div {@flint_parts[:panel]}>
        <div :if={handle?} {@flint_parts[:handle]}></div>

        <div :if={header?} {@flint_parts[:header]} class={slot_class(@header)}>
          {render_slot(@header)}
          <h2 :if={@title != []} {@flint_parts[:title]}>{render_slot(@title)}</h2>
          <p :if={@description != []} {@flint_parts[:description]}>{render_slot(@description)}</p>
        </div>

        <FlintUI.Base.close_button
          :if={@show_close}
          label={@close_label}
          {@flint_parts[:close]}
        >
          {render_slot(@close)}
        </FlintUI.Base.close_button>

        <div {@flint_parts[:body]}>{render_slot(@inner_block)}</div>

        <div :if={@footer != []} {@flint_parts[:footer]} class={slot_class(@footer)}>
          {render_slot(@footer)}
        </div>
      </div>
    </dialog>
    """
  end

  ## JS Helpers

  @doc """
  Opens the drawer with the given DOM id from a `Phoenix.LiveView.JS` command.

      <FlintUI.Base.button phx-click={FlintUI.Base.open_drawer("filters")}>Filters</FlintUI.Base.button>
  """
  def open_drawer(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :drawer, id, :open)
  end

  @doc """
  Closes the drawer with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def close_drawer(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :drawer, id, :close)
  end

  @doc """
  Toggles the drawer with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def toggle_drawer(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :drawer, id, :toggle)
  end

  defp close_click do
    FlintUI.Command.dispatch(%JS{}, :drawer, nil, :close, %{},
      to: {:closest, ~s([data-element="drawer"])}
    )
  end

  defp slot_class([entry | _]), do: Map.get(entry, :class)
  defp slot_class(_), do: nil

  defp slot_present?(assigns, name) do
    case Map.get(assigns, name) do
      nil -> false
      [] -> false
      _ -> true
    end
  end
end
