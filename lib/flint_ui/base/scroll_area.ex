defmodule FlintUI.Base.ScrollArea do
  @moduledoc """
  A scroll container with a stable frame, optional overlay scrollbars, and
  overflow-aware edge fades.

  ## Examples

      <FlintUI.scroll_area
        id="activity"
        class="fl-w-full fl-max-w-sm fl-rounded-lg fl-border fl-border-default"
        style="block-size: 20rem"
      >
        <div class="fl-p-md">
          <!-- long content -->
        </div>
      </FlintUI.scroll_area>

  The root needs a bounded size, either from its own `style` (`block-size`) or
  from its parent when it is a flex item (`fl-flex-1` with `fl-min-h-0`). The
  internal viewport scrolls; the root clips the bars and the rounded frame.

  ## Scrollbars

  Native scrollbars render by default. On fine pointers, the hook enhances the
  component with overlay bars that follow `visibility`:

    * `hover` — visible while the pointer is over the area or while scrolling.
    * `scroll` — visible only while scrolling, then hidden after
      `scroll_hide_delay`.
    * `always` — visible whenever the axis overflows.
    * `native` — never replace the native scrollbars.

  Touch devices and browsers without JavaScript keep the native scrollbars.
  The overlay bars are decorative (`aria-hidden`) and never enter the tab
  order.

  ## Overflow state

  The hook publishes `data-overflow-x`, `data-overflow-y`,
  `data-overflow-x-start`, `data-overflow-x-end`, `data-overflow-y-start`, and
  `data-overflow-y-end` on the root. Style the viewport with `mask-image` (or
  any other effect) from those hooks.

  ## Following new content

  Set `stick_to_end` to keep the viewport pinned to the end while the user is
  already there. Scrolling away releases the pin; scrolling back re-engages it.
  The root exposes `data-stuck` while the pin is active. Use `scroll_to/3` for
  an explicit jump.

  ## Accessibility

  When `focusable` is true (the default), the viewport receives
  `tabindex="0"` so keyboard users can scroll content that contains no
  focusable elements. Set `focusable={false}` for areas that already contain
  links or controls. Pass `aria_label` to expose the viewport as a named
  `region` landmark.

  Native keyboard scrolling, wheel, touch momentum, and screen-reader
  interaction are preserved.
  """

  use FlintUI.Component

  @impl true
  def meta do
    %Meta{
      name: :scroll_area,
      type: :layout,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{name: "id", value: "string", description: "Unique component DOM id."},
        %Meta.PartAttr{
          name: "phx-hook",
          value: "FlintUI.ScrollArea",
          description: "The JS hook that powers the overlay."
        },
        %Meta.PartAttr{
          name: "[data-element]",
          value: "scroll_area",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the root element."
        },
        %Meta.PartAttr{
          name: "[data-orientation]",
          value: ~s("vertical" | "horizontal" | "both"),
          description: "The scrolling axes."
        },
        %Meta.PartAttr{
          name: "[data-visibility]",
          value: ~s("hover" | "scroll" | "always" | "native"),
          description: "When the overlay scrollbars are shown."
        },
        %Meta.PartAttr{
          name: "[data-scroll-hide-delay]",
          value: "integer",
          description: "Milliseconds before the bars hide after scrolling."
        },
        %Meta.PartAttr{
          name: "[data-stick-to-end]",
          value: "boolean",
          description: "Present when new content should be followed at the end."
        },
        %Meta.PartAttr{
          name: "[data-enhanced]",
          value: "boolean",
          description: "Present when overlay scrollbars are active."
        },
        %Meta.PartAttr{
          name: "[data-visible]",
          value: "boolean",
          description: "Present while the overlay scrollbars are visible."
        },
        %Meta.PartAttr{
          name: "[data-overflow-x]",
          value: "boolean",
          description: "Present when content overflows horizontally."
        },
        %Meta.PartAttr{
          name: "[data-overflow-y]",
          value: "boolean",
          description: "Present when content overflows vertically."
        },
        %Meta.PartAttr{
          name: "[data-overflow-x-start]",
          value: "boolean",
          description: "Present when content is hidden at the inline start."
        },
        %Meta.PartAttr{
          name: "[data-overflow-x-end]",
          value: "boolean",
          description: "Present when content is hidden at the inline end."
        },
        %Meta.PartAttr{
          name: "[data-overflow-y-start]",
          value: "boolean",
          description: "Present when content is hidden at the block start."
        },
        %Meta.PartAttr{
          name: "[data-overflow-y-end]",
          value: "boolean",
          description: "Present when content is hidden at the block end."
        },
        %Meta.PartAttr{
          name: "[data-stuck]",
          value: "boolean",
          description: "Present while the viewport follows new content at the end."
        }
      ],
      viewport: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "viewport",
          description: "The native scroll container."
        },
        %Meta.PartAttr{
          name: "tabindex",
          value: "0",
          description: "Present when `focusable` is true."
        },
        %Meta.PartAttr{
          name: "role",
          value: "region",
          description: "Present when `aria_label` is set."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible name for the scroll region."
        }
      ],
      content: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "content",
          description: "The content wrapper inside the viewport."
        }
      ],
      scrollbar: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "scrollbar",
          description: "One overlay scrollbar per axis."
        },
        %Meta.PartAttr{
          name: "[data-orientation]",
          value: ~s("vertical" | "horizontal"),
          description: "The axis controlled by this bar."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The bars are decorative."
        }
      ],
      thumb: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "thumb",
          description: "The draggable thumb inside a scrollbar."
        },
        %Meta.PartAttr{
          name: "[data-orientation]",
          value: ~s("vertical" | "horizontal"),
          description: "The axis controlled by this thumb."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The thumb is decorative."
        }
      ],
      corner: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "corner",
          description: "The gap where both scrollbars meet."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "The corner is decorative."
        }
      ]
    ]
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{keys: "Arrow keys", description: "Scroll the viewport."},
      %Meta.Keyboard{keys: "Page Up / Page Down", description: "Scroll by one viewport."},
      %Meta.Keyboard{keys: "Home / End", description: "Jump to the start or end."}
    ]
  end

  @impl true
  def css_vars do
    [
      %Meta.CSSVar{
        name: "--fl-scroll-area-size",
        description: "The thickness of the scrollbars."
      },
      %Meta.CSSVar{
        name: "--fl-scroll-area-thumb",
        description: "The thumb fill."
      },
      %Meta.CSSVar{
        name: "--fl-scroll-area-track",
        description: "The track fill."
      },
      %Meta.CSSVar{
        name: "--fl-scroll-area-fade-size",
        description: "The length of each overflow fade."
      }
    ]
  end

  @impl true
  def commands do
    [
      %Meta.Command{
        name: "scroll_to",
        doc: "Scrolls the viewport to an edge or coordinate.",
        payload:
          "Optional `target` (`\"top\"`, `\"bottom\"`, `\"left\"`, `\"right\"`), `x`, `y`, and `behavior` (`\"smooth\"` or `\"auto\"`)."
      }
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "enhanced",
        description: "Overlay scrollbars are active.",
        selector: ~s([data-element="scroll_area"][data-enhanced])
      },
      %Meta.State{
        name: "visible",
        description: "The overlay scrollbars are visible.",
        selector: ~s([data-element="scroll_area"][data-visible])
      },
      %Meta.State{
        name: "overflow-x",
        description: "Content overflows horizontally.",
        selector: ~s([data-element="scroll_area"][data-overflow-x])
      },
      %Meta.State{
        name: "overflow-y",
        description: "Content overflows vertically.",
        selector: ~s([data-element="scroll_area"][data-overflow-y])
      },
      %Meta.State{
        name: "overflow-start",
        description: "Content is hidden at the start of an axis.",
        selector:
          ~s([data-element="scroll_area"][data-overflow-x-start], [data-element="scroll_area"][data-overflow-y-start])
      },
      %Meta.State{
        name: "overflow-end",
        description: "Content is hidden at the end of an axis.",
        selector:
          ~s([data-element="scroll_area"][data-overflow-x-end], [data-element="scroll_area"][data-overflow-y-end])
      },
      %Meta.State{
        name: "stuck",
        description: "The viewport follows new content at the end.",
        selector: ~s([data-element="scroll_area"][data-stuck])
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root: %{
        "id" => assigns.id,
        "phx-hook" => "FlintUI.ScrollArea",
        "data-element" => "scroll_area",
        "data-part" => "root",
        "data-orientation" => assigns.orientation,
        "data-visibility" => assigns.visibility,
        "data-scroll-hide-delay" => to_string(assigns.scroll_hide_delay),
        "data-stick-to-end" => assigns.stick_to_end
      },
      viewport: %{
        "data-part" => "viewport",
        "tabindex" => if(assigns.focusable, do: "0", else: nil),
        "role" => if(assigns.aria_label, do: "region", else: nil),
        "aria-label" => assigns.aria_label
      },
      content: %{"data-part" => "content"},
      scrollbar_vertical: %{
        "data-part" => "scrollbar",
        "data-orientation" => "vertical",
        "aria-hidden" => "true"
      },
      thumb_vertical: %{
        "data-part" => "thumb",
        "data-orientation" => "vertical",
        "aria-hidden" => "true"
      },
      scrollbar_horizontal: %{
        "data-part" => "scrollbar",
        "data-orientation" => "horizontal",
        "aria-hidden" => "true"
      },
      thumb_horizontal: %{
        "data-part" => "thumb",
        "data-orientation" => "horizontal",
        "aria-hidden" => "true"
      },
      corner: %{"data-part" => "corner", "aria-hidden" => "true"}
    }
  end

  @doc false
  attr :flint_parts, :map, default: nil, doc: false

  attr :id, :string, required: true, doc: "Unique component DOM id."

  attr :orientation, :string,
    default: "vertical",
    values: ~w(vertical horizontal both),
    doc: "The scrolling axes."

  attr :visibility, :string,
    default: "hover",
    values: ~w(hover scroll always native),
    doc: "When the overlay scrollbars are shown. `native` keeps the browser scrollbars."

  attr :scroll_hide_delay, :integer,
    default: 800,
    doc: "Milliseconds before the overlay scrollbars hide after scrolling."

  attr :aria_label, :string,
    default: nil,
    doc:
      "An accessible name for the scroll region. When set, the viewport becomes a named `region`."

  attr :focusable, :boolean,
    default: true,
    doc: "Whether the viewport receives `tabindex=\"0\"` for keyboard scrolling."

  attr :stick_to_end, :boolean,
    default: false,
    doc:
      "Whether to follow new content while the viewport is at the end. Scrolling away releases the pin."

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :inner_block, required: true, doc: "The scrollable content."

  @impl true
  def render(assigns) do
    ~H"""
    <div {@rest} {@flint_parts[:root]}>
      <div {@flint_parts[:viewport]}>
        <div {@flint_parts[:content]}>{render_slot(@inner_block)}</div>
      </div>
      <div {@flint_parts[:scrollbar_vertical]}>
        <div {@flint_parts[:thumb_vertical]}></div>
      </div>
      <div {@flint_parts[:scrollbar_horizontal]}>
        <div {@flint_parts[:thumb_horizontal]}></div>
      </div>
      <div {@flint_parts[:corner]}></div>
    </div>
    """
  end

  ## JS Helpers

  @doc """
  Scrolls a scroll area to an edge or coordinate.

  `target` may be `:top`, `:bottom`, `:left`, `:right`, `{:x, value}`,
  `{:y, value}`, or `{x, y}`. Use `scroll_to/3` to compose the command into a
  `Phoenix.LiveView.JS` pipeline, push it from a LiveView socket, or set
  options.
  """
  def scroll_to(id, target) when is_binary(id), do: scroll_to(id, target, [])

  @doc """
  Like `scroll_to/2`, with either a `Phoenix.LiveView.JS` command or a LiveView
  socket to compose into, or an options list.

  Accepts `scroll_to(js, id, target)`, `scroll_to(socket, id, target)`, or
  `scroll_to(id, target, opts)`.
  Options:

    * `:behavior` — `:smooth` (default) or `:auto`. Smooth scrolling is
      downgraded to `:auto` when the user prefers reduced motion.
  """
  def scroll_to(%JS{} = js, id, target), do: scroll_to(js, id, target, [])

  def scroll_to(%Phoenix.LiveView.Socket{} = socket, id, target) do
    scroll_to(socket, id, target, [])
  end

  def scroll_to(id, target, opts) when is_binary(id) do
    dispatch_scroll_to(%JS{}, id, target, opts)
  end

  @doc """
  Like `scroll_to/2`, with a `Phoenix.LiveView.JS` command or a LiveView socket
  and an options list.
  """
  def scroll_to(%JS{} = js, id, target, opts) do
    dispatch_scroll_to(js, id, target, opts)
  end

  def scroll_to(%Phoenix.LiveView.Socket{} = socket, id, target, opts) do
    dispatch_scroll_to(socket, id, target, opts)
  end

  defp dispatch_scroll_to(target, id, scroll_target, opts) do
    payload =
      scroll_target
      |> target_detail()
      |> Map.put(:behavior, behavior(opts))

    FlintUI.Command.dispatch(target, :scroll_area, id, :scroll_to, payload)
  end

  defp target_detail(:top), do: %{target: "top"}
  defp target_detail(:bottom), do: %{target: "bottom"}
  defp target_detail(:left), do: %{target: "left"}
  defp target_detail(:right), do: %{target: "right"}
  defp target_detail({:x, value}), do: %{x: value}
  defp target_detail({:y, value}), do: %{y: value}
  defp target_detail({x, y}), do: %{x: x, y: y}

  defp behavior(opts) do
    case Keyword.get(opts, :behavior, :smooth) do
      :auto -> "auto"
      "auto" -> "auto"
      :smooth -> "smooth"
      "smooth" -> "smooth"
      _ -> "smooth"
    end
  end
end
