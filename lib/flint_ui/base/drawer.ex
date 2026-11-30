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
  <FlintUI.drawer id="filters" opened={@filters_open}>
    <:title>Filters</:title>
    <:description>Narrow the results.</:description>

    <FlintUI.input name="query" label="Search" />

    <:footer>
      <FlintUI.button phx-click={FlintUI.close_drawer("filters")}>Apply</FlintUI.button>
    </:footer>
  </FlintUI.drawer>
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
  until the server renders a different value. Set `open_event`, `close_event`,
  or `toggle_event` to push the new state to the server; the payload is a map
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
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The stable DOM id that opens and closes the drawer by command."
        },
        %Meta.PartAttr{
          name: "phx-hook",
          value: "FlintUI.Drawer",
          description: "The JS hook that manages state, focus, drag, and dismissal."
        },
        %Meta.PartAttr{
          name: "[data-element]",
          value: "drawer",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "The native dialog root. Rendered as `sidebar` when nested in a shell."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("open" | "closed"),
          description: "Current open/closed state, managed by the hook."
        },
        %Meta.PartAttr{
          name: "[data-opened]",
          value: ~s("true" | "false"),
          description:
            "The server-driven open input. The hook applies it on mount and whenever the value changes."
        },
        %Meta.PartAttr{
          name: "[data-side]",
          value: ~s("start" | "end" | "top" | "bottom"),
          description: "The viewport edge the drawer is attached to."
        },
        %Meta.PartAttr{
          name: "[data-size]",
          value: ~s("xs" | "sm" | "md" | "lg" | "xl" | "full"),
          description: "The drawer's inline or block size."
        },
        %Meta.PartAttr{
          name: "[data-collapse]",
          value: ~s("always" | "sm" | "md" | "lg" | "xl" | "2xl" | "never"),
          description: "The breakpoint below which the drawer becomes an overlay."
        },
        %Meta.PartAttr{
          name: "[data-backdrop]",
          value: ~s("dim" | "blur" | "none"),
          description: "The backdrop treatment."
        },
        %Meta.PartAttr{
          name: "[data-inset]",
          value: "boolean",
          description: "Present when the panel is inset from the viewport edge."
        },
        %Meta.PartAttr{
          name: "[data-offset]",
          value: "number",
          description:
            "The pixel gap between the panel and every viewport edge. Absent when `offset` is `0`."
        },
        %Meta.PartAttr{
          name: "[data-modal]",
          value: "boolean",
          description:
            "Present when the open drawer uses native modal behavior and makes the rest of the page inert."
        },
        %Meta.PartAttr{
          name: "[data-drag]",
          value: ~s("none" | "dismiss" | "snap"),
          description: "The drag gesture the panel supports."
        },
        %Meta.PartAttr{
          name: "[data-snap-points]",
          value: "JSON array",
          description: "Viewport-height fractions the panel can rest at when `drag=\"snap\"`."
        },
        %Meta.PartAttr{
          name: "[data-close-threshold]",
          value: "number",
          description: "The fraction of the panel that must be dragged to close it."
        },
        %Meta.PartAttr{
          name: "[data-close-on-esc]",
          value: "boolean",
          description: "Present when `Escape` closes the drawer."
        },
        %Meta.PartAttr{
          name: "[data-close-on-backdrop]",
          value: "boolean",
          description: "Present when a backdrop click closes the drawer."
        },
        %Meta.PartAttr{
          name: "[data-lock-scroll]",
          value: "boolean",
          description: "Present when scroll is locked while the drawer is open."
        },
        %Meta.PartAttr{
          name: "[data-open-event]",
          value: "string",
          description: "Server event pushed when the drawer opens."
        },
        %Meta.PartAttr{
          name: "[data-close-event]",
          value: "string",
          description: "Server event pushed when the drawer closes."
        },
        %Meta.PartAttr{
          name: "[data-toggle-event]",
          value: "string",
          description: "Server event pushed on every open or close."
        },
        %Meta.PartAttr{
          name: "role",
          value: ~s("none" in flow),
          description:
            "The native dialog supplies dialog semantics in overlay mode. In flow the root uses `role=\"none\"` because it is part of the page."
        },
        %Meta.PartAttr{
          name: "aria-modal",
          value: "true",
          description: "Applied while the drawer is an open modal."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "An explicit accessible name from `aria_label`."
        },
        %Meta.PartAttr{
          name: "aria-labelledby",
          value: "string",
          description:
            "An explicit name from `aria_labelledby`, or the generated title id when a title slot is present."
        },
        %Meta.PartAttr{
          name: "aria-describedby",
          value: "string",
          description:
            "An explicit description from `aria_describedby`, or the generated description id when a description slot is present."
        }
      ],
      backdrop: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "backdrop",
          description: "The scrim behind an open modal drawer."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The scrim is decorative."
        }
      ],
      panel: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "panel",
          description: "The sliding surface. It is focusable as a fallback."
        },
        %Meta.PartAttr{
          name: "tabindex",
          value: "-1",
          description: "Lets the panel receive focus when it has no focusable content."
        }
      ],
      handle: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "handle",
          description: "The grab handle for a top or bottom drawer with drag enabled."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The handle is decorative; the panel handles pointer gestures."
        }
      ],
      header: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "header",
          description: "The header region around the title and description."
        }
      ],
      title: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "title",
          description: "The drawer heading."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The heading id, used as the drawer's `aria-labelledby`."
        }
      ],
      description: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "description",
          description: "Supporting text under the title."
        },
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "The description id, used as the drawer's `aria-describedby`."
        }
      ],
      close: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "close",
          description: "The built-in close button."
        },
        %Meta.PartAttr{
          name: "type",
          value: "button",
          description: "Prevents the close button from submitting an enclosing form."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible name of the close button, from `close_label`."
        },
        %Meta.PartAttr{
          name: "phx-click",
          value: "Phoenix.LiveView.JS",
          description: "Dispatches `fl:drawer:close` to the closest drawer."
        }
      ],
      close_icon: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "close-icon",
          description: "The fallback close glyph. The styled wrapper replaces it with an icon."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The fallback glyph is decorative."
        }
      ],
      body: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "body",
          description: "The scrollable content region."
        }
      ],
      footer: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "footer",
          description: "The optional footer region."
        }
      ]
    ]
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
  def events do
    [
      %Meta.Event{
        name: "fl:drawer:open",
        source: :client,
        doc:
          "Client command event that opens the drawer. Dispatch it with `open_drawer/2` or `Phoenix.LiveView.JS.dispatch/3`. Carries no payload."
      },
      %Meta.Event{
        name: "fl:drawer:close",
        source: :client,
        doc:
          "Client command event that closes the drawer. Dispatch it with `close_drawer/2` or `Phoenix.LiveView.JS.dispatch/3`. Carries no payload."
      },
      %Meta.Event{
        name: "fl:drawer:toggle",
        source: :client,
        doc:
          "Client command event that toggles the drawer. Dispatch it with `toggle_drawer/2` or `Phoenix.LiveView.JS.dispatch/3`. Carries no payload."
      },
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
  def states do
    [
      %Meta.State{
        name: "open",
        description: "The drawer is open.",
        selector: ~s([data-element="drawer"][data-state="open"])
      },
      %Meta.State{
        name: "closed",
        description: "The drawer is closed.",
        selector: ~s([data-element="drawer"][data-state="closed"])
      },
      %Meta.State{
        name: "dragging",
        description: "The pointer is dragging the panel.",
        selector: ~s([data-element="drawer"][data-dragging])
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
          "data-open-event" => assigns.open_event,
          "data-close-event" => assigns.close_event,
          "data-toggle-event" => assigns.toggle_event,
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
        "type" => "button",
        "data-part" => "close",
        "aria-label" => assigns.close_label,
        "phx-click" => close_click()
      },
      close_icon: %{"data-part" => "close-icon", "aria-hidden" => "true"},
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

  attr :flint_parts, :map, default: nil, doc: false

  attr :id, :string,
    required: true,
    doc: "The stable DOM id. It is used by `open_drawer/2`, toggles, and the server events."

  attr :opened, :boolean,
    default: false,
    doc:
      "The initial open state. Changing it after mount opens or closes the drawer, so the server can drive it too."

  attr :side, :string,
    values: ~w(start end top bottom),
    default: "end",
    doc: "The viewport edge the drawer is attached to."

  attr :size, :string,
    values: ~w(xs sm md lg xl full),
    default: "md",
    doc: "The panel size. `full` fills the viewport axis."

  attr :collapse, :string,
    values: ~w(always sm md lg xl 2xl never),
    default: "always",
    doc:
      "The breakpoint below which the drawer overlays the page. `always` overlays at every width; `never` stays in flow at every width."

  attr :backdrop, :string,
    values: ~w(dim blur none),
    default: "dim",
    doc:
      "The backdrop treatment. `dim` darkens the page, `blur` adds a blur filter, and `none` leaves it visible."

  attr :inset, :boolean,
    default: false,
    doc: "Whether the panel is inset from the viewport edge with a gutter and rounded corners."

  attr :offset, :integer,
    default: 0,
    doc:
      "The extra gap in pixels between the panel and every viewport edge. `0` adds no extra gap. `inset` supplies a token-based gutter and rounded corners; a positive `offset` overrides that gutter when both are set."

  attr :modal, :boolean,
    default: true,
    doc:
      "Whether an open drawer traps focus, makes the page inert, locks scroll, and shows the scrim. Set it to `false` for a non-blocking panel with no backdrop."

  attr :show_close, :boolean,
    default: true,
    doc: "Whether to render the built-in close button."

  attr :show_handle, :boolean,
    default: true,
    doc:
      "Whether to render the grab handle on a top or bottom drawer. Hide it to drag from the header instead."

  attr :close_label, :string,
    default: "Close",
    doc: "The accessible name for the built-in close button."

  attr :close_on_esc, :boolean,
    default: true,
    doc: "Whether pressing `Escape` closes the drawer."

  attr :close_on_backdrop, :boolean,
    default: true,
    doc: "Whether clicking the backdrop closes the drawer."

  attr :lock_scroll, :boolean,
    default: true,
    doc:
      "Whether to lock scroll while the drawer is open. Set it to `false` when the drawer lives in a scrolling region that must keep scrolling."

  attr :drag, :string,
    values: ~w(none dismiss snap),
    default: "dismiss",
    doc:
      "The drag gesture. `dismiss` closes toward the attached edge, and `snap` adds viewport-height snap points for top and bottom drawers."

  attr :snap_points, :list,
    default: [0.2, 0.4, 0.6, 0.8, 1.0],
    doc:
      "Viewport-height fractions a snapping top or bottom drawer can rest at, from least to most visible."

  attr :close_threshold, :float,
    default: 0.25,
    doc: "The fraction of the panel that must be dragged away to close it."

  attr :open_event, :string,
    default: nil,
    doc:
      "The server event pushed when the drawer opens. The payload is a map with `id` and `open`."

  attr :close_event, :string,
    default: nil,
    doc:
      "The server event pushed when the drawer closes. The payload is a map with `id` and `open`."

  attr :toggle_event, :string,
    default: nil,
    doc:
      "The server event pushed on every open or close. The payload is a map with `id` and `open`."

  attr :aria_label, :string,
    default: nil,
    doc:
      "An accessible name for the drawer dialog, applied as `aria-label`. Use it when the title slot is not a good name. It suppresses the generated title reference."

  attr :aria_labelledby, :string,
    default: nil,
    doc:
      "The DOM id of an element that names the drawer dialog, applied as `aria-labelledby`. Takes precedence over the generated title id."

  attr :aria_describedby, :string,
    default: nil,
    doc:
      "The DOM id of an element that describes the drawer dialog, applied as `aria-describedby`. Takes precedence over the generated description id."

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :header, doc: "Content above the title, such as a toolbar or eyebrow." do
    attr :class, :any, doc: "Additional classes for the header region."
  end

  slot :title, doc: "The drawer heading. It renders as an `h2` and names the panel."

  slot :description,
    doc: "Supporting text rendered under the title. It becomes the panel's description."

  slot :inner_block, doc: "The drawer body."

  slot :footer, doc: "Actions rendered in the footer region." do
    attr :class, :any, doc: "Additional classes for the footer region."
  end

  slot :close,
    doc:
      "Content for the close button. The styled wrapper supplies a close icon; the unstyled base falls back to a multiplication glyph."

  @impl true
  def render(assigns) do
    ~H"""
    <% close = render_slot(@close) %>
    <% close? = present?(close) %>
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

        <button :if={@show_close} {@flint_parts[:close]}>
          <%= if close? do %>
            {close}
          <% else %>
            <span {@flint_parts[:close_icon]} aria-hidden="true">&times;</span>
          <% end %>
        </button>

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

      <FlintUI.button phx-click={FlintUI.open_drawer("filters")}>Filters</FlintUI.button>
  """
  def open_drawer(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:drawer:open", to: "##{id}")
  end

  @doc """
  Closes the drawer with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def close_drawer(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:drawer:close", to: "##{id}")
  end

  @doc """
  Toggles the drawer with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def toggle_drawer(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:drawer:toggle", to: "##{id}")
  end

  defp close_click do
    JS.dispatch(%JS{}, "fl:drawer:close", to: {:closest, ~s([data-element="drawer"])})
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

  defp present?(nil), do: false
  defp present?(value) when is_binary(value), do: String.trim(value) != ""

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end
end
