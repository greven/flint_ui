defmodule FlintUI.Base.Intersect do
  @moduledoc """
  Reports when its element enters or leaves the viewport or a scroll container.

  The component is a behavior, not a box: it renders the element it observes, so
  the root itself is the target. Use it as a sentinel where a section should
  lazy-load, or once per item when each item needs to report visibility:

      <.intersect
        id="feed-sentinel"
        on_intersect="load_more"
        root_margin="400px 0px"
        once
      />

      <.intersect
        :for={item <- @items}
        id={"seen-\#{item.id}"}
        as="li"
        on_intersect="item_seen"
        once
      >
        {item.title}
      </.intersect>

  The hook publishes `data-enhanced` when it starts observing,
  `data-intersecting` while the element intersects, and `data-intersected` after
  the first intersection. `data-intersected` stays, so a reveal can run once and
  keep its final state. Style those hooks directly:

      [data-element="intersect"][data-enhanced]:not([data-intersecting]) {
        opacity: 0;
      }

  Gate the hidden state on `data-enhanced` so the content stays visible without
  the bundle. Without `flint.js` nothing is observed and no event is pushed.

  ## Server events

  `on_intersect` opts into a server push. The hook pushes the named event on
  every change of intersection state, including the first time a visible element
  is observed. It never pushes the initial "not intersecting" state, which is
  the resting state rather than a change. The payload is a map with the root DOM
  `id`, `intersecting`, and the `ratio` at the crossing:

      def handle_event("item_seen", %{"id" => id, "intersecting" => true}, socket) do
        {:noreply, mark_seen(socket, id)}
      end

  The DOM id is the payload identity, so keep `id` stable across renders. Without
  `on_intersect` the component is client-only: the CSS hooks still update, but
  no request is made.

  ## Options

  `threshold` is a space-separated list of visibility ratios from `0` to `1`, such
  as `"0 0.5 1"`. `root` is the id of a scroll container; the default root is the
  browser viewport. `root_margin` grows or shrinks that root's box, for example
  `"400px 0px"` to load before the element is visible. `once` stops observing
  after the first intersection, so only the entering state is reported.

  `disabled` renders the element without the hook, so a temporarily disabled
  observer costs nothing and does not publish state. The content still renders.

  ## Streams and `phx-viewport-*`

  This component is not a replacement for LiveView's `phx-viewport-top` and
  `phx-viewport-bottom` bindings. Those are purpose-built for infinite pagination
  on a stream container and include scroll anchoring and overrun correction.
  Prefer them for a stream edge:

      <div id="lots" phx-update="stream" phx-viewport-bottom="load_more">
        <div :for={{id, lot} <- @streams.lots} id={id}>...</div>
      </div>

  Do not pass a viewport binding to this component. LiveView installs one hook
  per element, so the viewport hook and the observer cannot coexist; the observer
  would not mount.

  ## Accessibility

  The component renders its content unchanged and adds no role or live region.
  It is not interactive, so it has no keyboard behavior. Do not remove revealed
  content from the accessibility tree based on intersection alone: hiding it with
  `opacity` or a transform keeps it available to assistive technology, while
  `display: none` does not.

  ## Keyboard

  The component is not interactive and adds no keyboard behavior.
  """

  use FlintUI.Component

  use FlintUI.Behavior,
    hook: "FlintUI.Intersect",
    events: [
      change: [
        source: :client,
        doc:
          "Dispatched on the root whenever the intersection state changes. Bubbles up the DOM. The event `detail`
          is a map with `intersecting` and `ratio`."
      ]
    ],
    server_callbacks: [
      on_intersect: [payload: [:id, :intersecting, :ratio]]
    ]

  @flint_schema [
    parts: [
      root: [
        %{
          name: "id",
          value: "string",
          doc: "The observed element's id. It is also the identity in the pushed event payload."
        },
        %{
          name: "phx-hook",
          value: "FlintUI.Intersect",
          doc: "The JS hook that observes the element. Omitted while `disabled` is set."
        },
        %{name: "[data-element]", value: "intersect", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the observed element."},
        %{
          name: "[data-threshold]",
          value: "string",
          doc: "Space-separated visibility ratios that trigger the observer."
        },
        %{
          name: "[data-root]",
          value: "string",
          doc: "The id of the scroll container to observe within. Absent for the viewport."
        },
        %{
          name: "[data-root-margin]",
          value: "string",
          doc: "A margin that grows or shrinks the root's observation box."
        },
        %{
          name: "[data-once]",
          value: "boolean",
          doc: "Present when observation stops after the first intersection."
        },
        %{
          name: "[data-on-intersect]",
          value: "string",
          doc: "The server event pushed when the intersection state changes."
        },
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when the observer is inactive."
        },
        %{
          name: "[data-enhanced]",
          value: "boolean",
          doc: "Present once the hook starts observing."
        },
        %{
          name: "[data-intersecting]",
          value: "boolean",
          doc: "Present while the element intersects."
        },
        %{
          name: "[data-intersected]",
          value: "boolean",
          doc: "Present after the first intersection and kept afterwards."
        }
      ]
    ],
    states: [
      {"enhanced", attr: "[data-enhanced]", doc: "The hook is observing the element."},
      {"intersecting",
       attr: "[data-intersecting]", doc: "The element is currently intersecting."},
      {"intersected",
       attr: "[data-intersected]", doc: "The element has intersected at least once."}
    ]
  ]

  @viewport_bindings [
    :phx_viewport_top,
    :phx_viewport_bottom,
    :"phx-viewport-top",
    :"phx-viewport-bottom",
    "phx-viewport-top",
    "phx-viewport-bottom"
  ]

  @impl true
  def meta do
    %Meta{
      name: :intersect,
      type: :helper,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    reject_viewport_bindings!(Map.get(assigns, :rest))

    %{
      root:
        %{
          "id" => assigns.id,
          "phx-hook" => if(assigns.disabled, do: nil, else: hook_name()),
          "data-element" => "intersect",
          "data-part" => "root",
          "data-threshold" => assigns.threshold,
          "data-root" => assigns.root,
          "data-root-margin" => assigns.root_margin,
          "data-once" => assigns.once,
          "data-disabled" => assigns.disabled
        }
        |> Map.merge(server_callback_attrs(assigns))
    }
  end

  @doc false
  schema_attrs(:render,
    attrs: [
      %{
        name: :id,
        type: :string,
        required: true,
        doc: "Unique, stable DOM id for the observed element."
      },
      %{
        name: :as,
        type: :string,
        default: "div",
        doc: "The HTML element to render and observe. Use a semantic tag such as `li` or `tr`."
      },
      %{
        name: :threshold,
        type: :string,
        default: "0",
        doc:
          "A space-separated list of visibility ratios from `0` to `1`, for example `\"0 0.5 1\"`."
      },
      %{
        name: :root,
        type: :string,
        default: nil,
        doc:
          "The id of a scroll container to observe within. The browser viewport is the default."
      },
      %{
        name: :root_margin,
        type: :string,
        default: "0px",
        doc:
          "A margin around the root's box, such as `\"400px 0px\"`, to trigger before the element is visible."
      },
      %{
        name: :once,
        type: :boolean,
        default: false,
        doc: "Whether to stop observing after the first intersection."
      },
      %{
        name: :on_intersect,
        type: :string,
        default: nil,
        doc: "The server event pushed when the intersection state changes. The payload has the
          element `id`, `intersecting`, and `ratio`."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc: "Whether to render the element without observing it."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :inner_block,
        doc: "The content to render inside the observed element. Omit it for an empty sentinel."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </.dynamic_tag>
    """
  end

  defp reject_viewport_bindings!(rest) when is_map(rest) do
    case Enum.find(@viewport_bindings, &Map.has_key?(rest, &1)) do
      nil ->
        :ok

      key ->
        raise ArgumentError, """
        #{key} cannot be passed to a FlintUI intersection observer.

        LiveView allows one hook per element, so a viewport binding would replace
        the observer's hook and the observer would not mount. Put the binding on
        the stream container and use `phx-viewport-top` or `phx-viewport-bottom`
        for stream pagination.
        """
    end
  end

  defp reject_viewport_bindings!(_rest), do: :ok
end
