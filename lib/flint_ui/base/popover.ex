defmodule FlintUI.Base.Popover do
  @moduledoc """
  An interactive surface anchored to a trigger. Unlike a tooltip, a popover can
  contain links, buttons, forms, and other focusable content, and it stays open
  until the user dismisses it or an application action closes it.

  Use a popover for menus, filters, account switchers, rich hints, and small
  forms. Use a tooltip for a short, non-interactive description, and
  `FlintUI.Base.modal` for a task that needs the whole page.

  ## Examples

  Wrap the popover around the element that should trigger it. The first element
  in the default slot becomes the trigger:

      <FlintUI.Base.popover>
        <FlintUI.Base.button>Account</FlintUI.Base.button>
        <:content>
          <FlintUI.Base.button variant="ghost">Sign out</FlintUI.Base.button>
        </:content>
      </FlintUI.Base.popover>

  The hook needs a DOM id, so the component generates one when `id` is omitted.
  A generated id changes on every render while the `data-part` hooks do not, so
  pass `id` only when you need a stable handle — for example to target the
  popover with `open_popover/2` from a control inside its content. The content
  id is derived as `<id>-content`.

  Only the first element in the default slot becomes the trigger — wrap a group
  in one element when the popover should describe the group. The trigger keeps
  its own role and accessible name; the hook only adds the ARIA wiring described
  under `## Accessibility` below, so there are no attributes to spread.

  ## Positioning

  `placement` picks the preferred side (`bottom` by default, or `top`, `left`,
  and `right`) and `align` picks the alignment along that side (`start`,
  `center`, `end`). The content flips to the opposite side when the preferred one
  does not fit, and shifts along the trigger to stay inside the viewport.

  `offset` is the base gap between the trigger and the content in pixels. When
  `arrow` is set, the stylesheet's `--fl-popover-arrow-gap` (4 px in the default
  theme) is added so the arrow keeps its clearance. `arrow` toggles the pointing
  arrow.

  The content is rendered in the browser's top layer with the
  [Popover API](https://developer.mozilla.org/en-US/docs/Web/API/Popover_API),
  so an `overflow: hidden` ancestor, a transformed parent, or a sibling with a
  high `z-index` cannot clip or cover it.

  ## Portal

  Set `portal` to move the content into another part of the DOM with
  [`Phoenix.Component.portal/1`](https://hexdocs.pm/phoenix_live_view/Phoenix.Component.html#portal/1).
  The target defaults to `body` and can be changed with `portal_target`, which is
  a CSS selector that identifies a unique target element.

  Portalling keeps the content next to the document root for consumers whose
  layout would otherwise affect it, but the trade-off is inheritance: CSS custom
  properties set on the popover root, including the public `--fl-popover-*`
  variables, do not reach portalled content. Set those variables on
  `[data-part="content"][data-popover-content]` instead. Keep the default when
  you can — the content stays a normal child of the root, so LiveView patches it
  like any other element.

  ## Delays

  A popover opens on click and on `Enter`/`Space` immediately. To also open it on
  hover, set `open_on_hover`; `open_delay` is then how long the pointer must rest
  on the trigger before it opens, and `close_delay` is how long it stays open
  after the pointer leaves. A click on a hover-opened popover pins it open and
  moves focus into the content.

  `dismissible` defaults to `true`. When it is `false`, clicking outside and
  pressing `Escape` do not close the popover. Use
  `close_popover/2` or set `opened` to `false` from the server to close it.

  ## Controlled state

  `opened` is the initial open state and remains a server-driven input: changing
  it after mount opens or closes the popover. User opens and closes are
  client-side until the server renders a different value, so set `on_open`,
  `on_close`, or `on_toggle` to push the new state to the server. The
  payload is a map with the popover's `id` and `open` state. Pass a stable `id`
  when you handle those events, since a generated id changes on every render.

  Use `open_popover/2`, `close_popover/2`, and `toggle_popover/2` to drive the
  component from a `Phoenix.LiveView.JS` command.

  ## Accessibility

  The content carries `role="dialog"`. The trigger receives
  `aria-haspopup="dialog"`, `aria-expanded`, and `aria-controls` pointing at the
  content.

  The hook names the dialog after its trigger: it gives the trigger a DOM id when
  it has none and points the content's `aria-labelledby` at it. Pass `aria_label`
  (or `aria_labelledby` pointing at a heading inside the content) when the
  trigger's name is not a good dialog name.

  Opening with a click, `Enter`, `Space`, or a JS command moves focus to the
  first focusable element in the content, or to the content itself when it has
  none. Closing with `Escape` or a JS command returns focus to the trigger;
  clicking outside does not steal focus from the element that was clicked.

  While closed, the content is `display: none` (a closed popover), so it is
  neither exposed nor focusable.

  The popover follows the
  [WAI-ARIA dialog pattern](https://www.w3.org/WAI/ARIA/apg/patterns/dialog-modal/).
  A toolbar or menu with roving focus inside a popover needs its own keyboard
  behaviour; this component provides the surface, not the collection.

  ## Keyboard

  - `Enter` - opens or closes the popover when the trigger is focused.
  - `Space` - opens or closes the popover when the trigger is focused.
  - `Escape` - closes the popover and returns focus to the trigger, unless
    `dismissible` is `false`.
  - `Tab` / `Shift+Tab` - moves focus through the content.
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
          value: "FlintUI.Popover",
          doc: "The JS hook that positions, focuses, and dismisses the popover."
        },
        %{name: "[data-element]", value: "popover", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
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
          name: "[data-placement]",
          value: "\"top\" | \"bottom\" | \"left\" | \"right\"",
          doc: "Preferred side of the trigger, from the `placement` attribute."
        },
        %{
          name: "[data-align]",
          value: "\"start\" | \"center\" | \"end\"",
          doc: "Preferred alignment along the side, from the `align` attribute."
        },
        %{
          name: "[data-offset]",
          value: "number",
          doc: "Gap between the trigger and the content, in pixels."
        },
        %{
          name: "[data-open-delay]",
          value: "number",
          doc: "Hover delay before the popover opens, in milliseconds."
        },
        %{
          name: "[data-close-delay]",
          value: "number",
          doc: "Hover delay before the popover closes, in milliseconds."
        },
        %{
          name: "[data-open-on-hover]",
          value: "boolean",
          doc: "Present when the popover may open on hover."
        },
        %{
          name: "[data-dismissible]",
          value: "boolean",
          doc: "Present when outside clicks and `Escape` close the popover."
        },
        %{
          name: "[data-portal]",
          value: "boolean",
          doc: "Present when the content is rendered through a Phoenix portal."
        },
        %{
          name: "[data-on-open]",
          value: "string",
          doc: "Server event pushed when the popover opens."
        },
        %{
          name: "[data-on-close]",
          value: "string",
          doc: "Server event pushed when the popover closes."
        },
        %{
          name: "[data-on-toggle]",
          value: "string",
          doc: "Server event pushed on every open or close."
        }
      ],
      trigger: [
        %{
          name: "id",
          value: "string",
          doc:
            "Applied by the hook when the trigger has none. The content uses it as its accessible name."
        },
        %{
          name: "[data-part]",
          value: "trigger",
          doc:
            "Applied by the hook to the first element in the default slot, identifying it as the trigger."
        },
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state, applied by the hook."
        },
        %{
          name: "aria-haspopup",
          value: "dialog",
          doc: "Tells assistive technology that the trigger opens a dialog."
        },
        %{
          name: "aria-expanded",
          value: "true | false",
          doc: "Whether the popover content is open."
        },
        %{
          name: "aria-controls",
          value: "string",
          doc: "The ID of the content element, applied by the hook."
        }
      ],
      content: [
        %{name: "id", value: "string", doc: "Content element ID (derived from the root id)."},
        %{name: "role", value: "dialog", doc: "The dialog role."},
        %{
          name: "aria-label",
          value: "string",
          doc: "An explicit accessible name from the `aria_label` attribute."
        },
        %{
          name: "aria-labelledby",
          value: "string",
          doc:
            "An explicit accessible name from `aria_labelledby`, or the trigger id published by the hook."
        },
        %{
          name: "tabindex",
          value: "-1",
          doc: "Lets the content receive focus when it contains no focusable element."
        },
        %{
          name: "popover",
          value: "manual",
          doc: "Renders the content in the top layer; the hook shows and hides it explicitly."
        },
        %{name: "[data-part]", value: "content", doc: "Identifies the content element."},
        %{
          name: "[data-popover-content]",
          value: "boolean",
          doc:
            "Presence hook for the content element. It survives portalling, where a root-scoped selector would not."
        },
        %{
          name: "[data-elevation]",
          value: "boolean",
          doc:
            "Presence hook that applies the shared raised-surface trim and elevation. It travels with the content through a portal."
        },
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc:
            "Current open/closed state, managed by the hook. The content only joins the open state after it has been positioned."
        },
        %{
          name: "[data-side]",
          value: "\"top\" | \"bottom\" | \"left\" | \"right\"",
          doc:
            "The resolved side after collision handling, published by the hook. It can differ from `placement` when the content flips."
        },
        %{
          name: "[data-align]",
          value: "\"start\" | \"center\" | \"end\"",
          doc: "The resolved alignment after collision handling, published by the hook."
        }
      ],
      arrow: [
        %{
          name: "[data-part]",
          value: "arrow",
          doc: "Identifies the arrow element. Rendered only when `arrow` is set."
        },
        %{name: "aria-hidden", value: "true", doc: "The arrow is decorative."}
      ]
    ],
    states: [
      {"open", attr: "[data-state]", value: "open", doc: "The popover is open."},
      {"closed", attr: "[data-state]", value: "closed", doc: "The popover is closed."}
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :popover,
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
        description: "Opens or closes the popover when the trigger is focused."
      },
      %Meta.Keyboard{
        keys: "Space",
        description: "Opens or closes the popover when the trigger is focused."
      },
      %Meta.Keyboard{
        keys: "Escape",
        description:
          "Closes the popover and returns focus to the trigger, unless `dismissible` is `false`."
      },
      %Meta.Keyboard{
        keys: "Tab | Shift+Tab",
        description: "Moves focus through the content."
      }
    ]
  end

  @impl true
  def css_vars do
    [
      %Meta.CSSVar{
        name: "--_fl-popover-arrow-x",
        description:
          "Runtime-only horizontal offset of the arrow along the content, in pixels, published by the hook."
      },
      %Meta.CSSVar{
        name: "--_fl-popover-arrow-y",
        description:
          "Runtime-only vertical offset of the arrow along the content, in pixels, published by the hook."
      }
    ]
  end

  @impl true
  def commands do
    [
      %Meta.Command{
        name: "open",
        doc: "Opens the popover.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "close",
        doc: "Closes the popover.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "toggle",
        doc: "Toggles the popover.",
        result: "`open` boolean state."
      }
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "fl:popover:change",
        source: :client,
        doc:
          "Dispatched on the root whenever the open state changes. Bubbles up the DOM. The event `detail` is a map with a `state` key (`\"open\"` or `\"closed\"`)."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    id = assigns.id || FlintUI.API.use_id("fl-popover")
    content_id = "#{id}-content"
    opened = if assigns.opened, do: "true", else: "false"
    state = if assigns.opened, do: "open", else: "closed"

    %{
      root: %{
        "id" => id,
        "phx-hook" => "FlintUI.Popover",
        "data-element" => "popover",
        "data-part" => "root",
        "data-state" => state,
        "data-opened" => opened,
        "data-placement" => assigns.placement,
        "data-align" => assigns.align,
        "data-offset" => to_string(assigns.offset),
        "data-open-delay" => to_string(assigns.open_delay),
        "data-close-delay" => to_string(assigns.close_delay),
        "data-open-on-hover" => assigns.open_on_hover,
        "data-dismissible" => assigns.dismissible,
        "data-portal" => assigns.portal,
        "data-on-open" => assigns.on_open,
        "data-on-close" => assigns.on_close,
        "data-on-toggle" => assigns.on_toggle
      },
      content: %{
        "id" => content_id,
        "role" => "dialog",
        "aria-label" => assigns.aria_label,
        "aria-labelledby" => assigns.aria_labelledby,
        "tabindex" => "-1",
        "popover" => "manual",
        "data-part" => "content",
        "data-popover-content" => true,
        "data-elevation" => true,
        "data-state" => "closed",
        "data-side" => assigns.placement,
        "data-align" => assigns.align
      },
      arrow: %{
        "data-part" => "arrow",
        "aria-hidden" => "true"
      }
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :id,
        type: :string,
        default: nil,
        doc:
          "The DOM id. Generated when omitted; pass one only when you need a stable handle from your own CSS or JS, such as targeting the popover with `open_popover/2`."
      },
      %{
        name: :placement,
        type: :string,
        default: "bottom",
        values: ~w(top bottom left right),
        doc:
          "Preferred side of the trigger. The content flips to the opposite side when it does not fit."
      },
      %{
        name: :align,
        type: :string,
        default: "center",
        values: ~w(start center end),
        doc: "Preferred alignment along the side. The content shifts to stay inside the viewport."
      },
      %{
        name: :offset,
        type: :integer,
        default: 4,
        doc:
          "Gap between the trigger and the content, in pixels. When `arrow` is set, `--fl-popover-arrow-gap` is added on top of this gap."
      },
      %{
        name: :arrow,
        type: :boolean,
        default: false,
        doc:
          "Whether to render the arrow pointing at the trigger. The arrow needs room, so `--fl-popover-arrow-gap` is added to `offset`."
      },
      %{
        name: :portal,
        type: :boolean,
        default: false,
        doc:
          "Whether to render the content through a Phoenix portal. The content leaves the root's DOM subtree, so its CSS variables no longer inherit from the root."
      },
      %{
        name: :portal_target,
        type: :string,
        default: "body",
        doc:
          "The CSS selector of the portal target. It must identify a unique element. Used when `portal` is set."
      },
      %{
        name: :opened,
        type: :boolean,
        default: false,
        doc:
          "The initial open state. Changing it after mount opens or closes the popover, so the server can drive it too."
      },
      %{
        name: :dismissible,
        type: :boolean,
        default: true,
        doc:
          "Whether clicking outside or pressing `Escape` closes the popover. Set it to `false` to require an explicit close."
      },
      %{
        name: :open_on_hover,
        type: :boolean,
        default: false,
        doc:
          "Whether the popover may open on hover. When `false`, it opens only on click, `Enter`, `Space`, or a JS command."
      },
      %{
        name: :open_delay,
        type: :integer,
        default: 0,
        doc: "Hover delay before the popover opens, in milliseconds. Requires `open_on_hover`."
      },
      %{
        name: :close_delay,
        type: :integer,
        default: 0,
        doc: "Hover delay before the popover closes, in milliseconds. Requires `open_on_hover`."
      },
      %{
        name: :on_open,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when the popover opens. The payload is a map with `id` and `open`."
      },
      %{
        name: :on_close,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when the popover closes. The payload is a map with `id` and `open`."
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
          "An accessible name for the dialog content, applied as `aria-label`. Use it when the trigger's name is not a good dialog name. The hook otherwise labels the content with the trigger's name."
      },
      %{
        name: :aria_labelledby,
        type: :string,
        default: nil,
        doc:
          "The DOM id of an element inside the content that names the dialog, applied as `aria-labelledby`. Takes precedence over the hook's trigger-based label."
      },
      %{name: :as, type: :string, default: "div", doc: "The HTML element to render the root as."},
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :inner_block,
        required: true,
        doc:
          "The trigger. The first element in the slot becomes the trigger; the hook marks it and wires its ARIA state."
      },
      %{name: :content, required: true, doc: "The popover content."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
      <%= if @portal do %>
        <.portal
          id={@flint_parts[:root]["id"] <> "-portal"}
          target={@portal_target}
        >
          <div {@flint_parts[:content]}>
            <span :if={@arrow} {@flint_parts[:arrow]}></span>
            {render_slot(@content)}
          </div>
        </.portal>
      <% else %>
        <div {@flint_parts[:content]}>
          <span :if={@arrow} {@flint_parts[:arrow]}></span>
          {render_slot(@content)}
        </div>
      <% end %>
    </.dynamic_tag>
    """
  end

  ## JS Helpers

  @doc """
  Opens the popover with the given DOM id from a `Phoenix.LiveView.JS` command.

  The command targets the popover root, so it works from any element:

      <FlintUI.Base.button phx-click={FlintUI.Base.open_popover("filters")}>Filters</FlintUI.Base.button>
  """
  def open_popover(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :popover, id, :open)
  end

  @doc """
  Closes the popover with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def close_popover(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :popover, id, :close)
  end

  @doc """
  Toggles the popover with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def toggle_popover(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :popover, id, :toggle)
  end
end
