defmodule FlintUI.Base.ScrollArea do
  @moduledoc """
  A scroll container with a stable frame, optional overlay scrollbars, and
  overflow-aware edge fades.

  ## Examples

      <FlintUI.Base.scroll_area
        id="activity"
        class="fl-w-full fl-max-w-sm fl-rounded-lg fl-border fl-border-default"
        style="block-size: 20rem"
      >
        <div class="fl-p-md">
          <!-- long content -->
        </div>
      </FlintUI.Base.scroll_area>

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

  use FlintUI.Behavior,
    hook: "FlintUI.ScrollArea",
    commands: [
      scroll_to: [
        doc: "Scrolls the viewport to an edge or coordinate.",
        payload:
          "Optional `target` (`\"top\"`, `\"bottom\"`, `\"left\"`, `\"right\"`), `x`, `y`, and `behavior` (`\"smooth\"` or `\"auto\"`).",
        helper: :scroll_to,
        generate: false
      ]
    ]

  @flint_schema [
    parts: [
      root: [
        %{name: "id", value: "string", doc: "Unique component DOM id."},
        %{
          name: "phx-hook",
          value: "FlintUI.ScrollArea",
          doc: "The JS hook that powers the overlay."
        },
        %{name: "[data-element]", value: "scroll_area", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
        %{
          name: "[data-orientation]",
          value: "\"vertical\" | \"horizontal\" | \"both\"",
          doc: "The scrolling axes."
        },
        %{
          name: "[data-visibility]",
          value: "\"hover\" | \"scroll\" | \"always\" | \"native\"",
          doc: "When the overlay scrollbars are shown."
        },
        %{
          name: "[data-scroll-hide-delay]",
          value: "integer",
          doc: "Milliseconds before the bars hide after scrolling."
        },
        %{
          name: "[data-stick-to-end]",
          value: "boolean",
          doc: "Present when new content should be followed at the end."
        },
        %{
          name: "[data-enhanced]",
          value: "boolean",
          doc: "Present when overlay scrollbars are active."
        },
        %{
          name: "[data-visible]",
          value: "boolean",
          doc: "Present while the overlay scrollbars are visible."
        },
        %{
          name: "[data-overflow-x]",
          value: "boolean",
          doc: "Present when content overflows horizontally."
        },
        %{
          name: "[data-overflow-y]",
          value: "boolean",
          doc: "Present when content overflows vertically."
        },
        %{
          name: "[data-overflow-x-start]",
          value: "boolean",
          doc: "Present when content is hidden at the inline start."
        },
        %{
          name: "[data-overflow-x-end]",
          value: "boolean",
          doc: "Present when content is hidden at the inline end."
        },
        %{
          name: "[data-overflow-y-start]",
          value: "boolean",
          doc: "Present when content is hidden at the block start."
        },
        %{
          name: "[data-overflow-y-end]",
          value: "boolean",
          doc: "Present when content is hidden at the block end."
        },
        %{
          name: "[data-stuck]",
          value: "boolean",
          doc: "Present while the viewport follows new content at the end."
        }
      ],
      viewport: [
        %{name: "[data-part]", value: "viewport", doc: "The native scroll container."},
        %{name: "tabindex", value: "0", doc: "Present when `focusable` is true."},
        %{name: "role", value: "region", doc: "Present when `aria_label` is set."},
        %{name: "aria-label", value: "string", doc: "The accessible name for the scroll region."}
      ],
      content: [
        %{name: "[data-part]", value: "content", doc: "The content wrapper inside the viewport."}
      ],
      scrollbar: [
        %{name: "[data-part]", value: "scrollbar", doc: "One overlay scrollbar per axis."},
        %{
          name: "[data-orientation]",
          value: "\"vertical\" | \"horizontal\"",
          doc: "The axis controlled by this bar."
        },
        %{name: "aria-hidden", value: "true", doc: "The bars are decorative."}
      ],
      thumb: [
        %{name: "[data-part]", value: "thumb", doc: "The draggable thumb inside a scrollbar."},
        %{
          name: "[data-orientation]",
          value: "\"vertical\" | \"horizontal\"",
          doc: "The axis controlled by this thumb."
        },
        %{name: "aria-hidden", value: "true", doc: "The thumb is decorative."}
      ],
      corner: [
        %{name: "[data-part]", value: "corner", doc: "The gap where both scrollbars meet."},
        %{name: "aria-hidden", value: "true", doc: "The corner is decorative."}
      ]
    ],
    states: [
      {"enhanced", attr: "[data-enhanced]", doc: "Overlay scrollbars are active."},
      {"visible", attr: "[data-visible]", doc: "The overlay scrollbars are visible."},
      {"overflow-x", attr: "[data-overflow-x]", doc: "Content overflows horizontally."},
      {"overflow-y", attr: "[data-overflow-y]", doc: "Content overflows vertically."},
      {"overflow-start",
       selector:
         "[data-element=\"scroll_area\"][data-overflow-x-start], [data-element=\"scroll_area\"][data-overflow-y-start]",
       doc: "Content is hidden at the start of an axis."},
      {"overflow-end",
       selector:
         "[data-element=\"scroll_area\"][data-overflow-x-end], [data-element=\"scroll_area\"][data-overflow-y-end]",
       doc: "Content is hidden at the end of an axis."},
      {"stuck", attr: "[data-stuck]", doc: "The viewport follows new content at the end."}
    ]
  ]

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
  def build_attrs(assigns) do
    %{
      root: %{
        "id" => assigns.id,
        "phx-hook" => hook_name(),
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
  schema_attrs(:render,
    attrs: [
      %{name: :id, type: :string, required: true, doc: "Unique component DOM id."},
      %{
        name: :orientation,
        type: :string,
        default: "vertical",
        values: ~w(vertical horizontal both),
        doc: "The scrolling axes."
      },
      %{
        name: :visibility,
        type: :string,
        default: "hover",
        values: ~w(hover scroll always native),
        doc: "When the overlay scrollbars are shown. `native` keeps the browser scrollbars."
      },
      %{
        name: :scroll_hide_delay,
        type: :integer,
        default: 800,
        doc: "Milliseconds before the overlay scrollbars hide after scrolling."
      },
      %{
        name: :aria_label,
        type: :string,
        default: nil,
        doc:
          "An accessible name for the scroll region. When set, the viewport becomes a named `region`."
      },
      %{
        name: :focusable,
        type: :boolean,
        default: true,
        doc: "Whether the viewport receives `tabindex=\"0\"` for keyboard scrolling."
      },
      %{
        name: :stick_to_end,
        type: :boolean,
        default: false,
        doc:
          "Whether to follow new content while the viewport is at the end. Scrolling away releases the pin."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The scrollable content."}
    ]
  )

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
