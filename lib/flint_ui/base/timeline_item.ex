defmodule FlintUI.Base.TimelineItem do
  @moduledoc """
  One event in a `FlintUI.timeline`.

  An item draws a marker, the connector to its neighbours, and the event's
  content. Every slot is optional, so an item can show only a title, a
  timestamp, opposite content, or custom content:

      <FlintUI.timeline_item state="completed">
        <:opposite><time datetime="2025-03-15">Mar 15</time></:opposite>
        <:title>Project kickoff</:title>
        <:description>Set the milestones and allocated the team.</:description>
      </FlintUI.timeline_item>

  `state` describes where the event sits relative to now:

    * `nil` (the default) leaves the event without a state.
    * `upcoming` is a known event that has not happened yet.
    * `current` is the event in progress.
    * `completed` is an event that has already happened.

  The generated styled component colors the marker for `current` and
  `completed`. The rail into a `completed` event is solid and colored from
  either side, so a completed step can stand alone between unknown ones. Into a
  `current` event the rail is solid and colored only when it leaves a reached
  event; otherwise it is dashed and neutral. Into an `upcoming` event it is
  dashed, colored when it leaves a reached event. Into an event with no state,
  the rail is dashed and neutral.

  Set `state` to `nil` to leave an event without a state. The state is
  presentational only; it does not disable anything or change the reading
  order.

  ## Opposite content

  The `:opposite` slot renders on the other side of the rail from the main
  content, usually a date, time, badge, or version. In a vertical timeline that
  is the other column; in a horizontal timeline it is the row above the rail.
  The slot stays before the rail in the document, so the reading order is the
  same no matter which side the item renders on.

  ## Marker

  The marker is a dot by default. Use the `:marker` slot for an icon, an
  avatar, or a small status indicator. A custom marker is not hidden from
  assistive technology, unlike the default dot, so give an image meaningful alt
  text when it carries information. The generated styled wrapper also accepts
  an `icon` shortcut that renders the marker icon for you.

  The timeline root controls where the marker sits with `marker_placement` and
  `marker_alignment`, and how a horizontal event aligns with its marker through
  `content_alignment`.

  ## Time

  Put an inline timestamp in the `:time` slot. When `datetime` is set, the slot
  renders inside a native `<time>` element with that machine-readable value.
  Without `datetime`, the timestamp renders in a plain text element, so label it
  exactly as a reader should see it. Use `:opposite` when the timestamp belongs
  on the other side of the rail.

  ## Accessibility

  The item is a native `<li>` inside the timeline's ordered list, so its
  position in the sequence comes from the document structure. The default
  marker and the connector are decorative and hidden from assistive technology.
  A custom marker keeps its own semantics and is not hidden.

  ## Keyboard

  The item adds no keyboard behavior. Links and buttons inside its content keep
  their native behavior.
  """

  use FlintUI.Component

  @impl true
  def meta do
    %Meta{
      name: :timeline_item,
      type: :data,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "[data-element]",
          value: "timeline_item",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the list item that holds one event."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("upcoming" | "current" | "completed"),
          description:
            "The event's position relative to now, for styling. Omitted when `state` is `nil`."
        }
      ],
      opposite: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "opposite",
          description:
            "Identifies the content on the other side of the rail, rendered from the `:opposite` slot."
        }
      ],
      rail: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "rail",
          description: "Identifies the marker column, which holds the marker and the connector."
        }
      ],
      marker: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "marker",
          description:
            "Identifies the event marker. It holds the `:marker` slot content, or draws the default dot when empty."
        },
        %Meta.PartAttr{
          name: "[data-filled]",
          value: "boolean",
          description: "Present when the `:marker` slot supplies content."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description:
            "Hides the default decorative dot from assistive technology. Omitted when the `:marker` slot supplies content."
        }
      ],
      connector: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "connector",
          description:
            "Identifies the line connecting this marker to the previous and next events. Each item has a start and an end segment, so the rail stays continuous around a marker."
        },
        %Meta.PartAttr{
          name: "[data-connector]",
          value: ~s("start" | "end"),
          description:
            "Distinguishes the segment above or before the marker (`start`) from the segment below or after it (`end`)."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description: "Hides the decorative connector from assistive technology."
        }
      ],
      content: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "content",
          description: "Identifies the column that holds the event's time and text."
        }
      ],
      time: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "time",
          description:
            "Identifies the inline timestamp from the `:time` slot: a `<time>` element when `datetime` is set, otherwise a `<span>`."
        },
        %Meta.PartAttr{
          name: "datetime",
          value: "string",
          description: "The machine-readable date or time, present on the `<time>` element."
        }
      ],
      title: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "title",
          description: "Identifies the event title, rendered from the `:title` slot."
        }
      ],
      description: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "description",
          description: "Identifies the supporting text, rendered from the `:description` slot."
        }
      ],
      body: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "body",
          description: "Identifies additional content rendered from the default slot."
        }
      ]
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "current",
        description: "The event currently in progress.",
        selector: ~s([data-element="timeline_item"][data-state="current"])
      },
      %Meta.State{
        name: "completed",
        description: "An event that has already happened.",
        selector: ~s([data-element="timeline_item"][data-state="completed"])
      },
      %Meta.State{
        name: "upcoming",
        description: "A known future event. The rail into it is dashed.",
        selector: ~s([data-element="timeline_item"][data-state="upcoming"])
      },
      %Meta.State{
        name: "none",
        description: "No state is set. The rail into it stays dashed and neutral.",
        selector: ~s|[data-element="timeline_item"]:not([data-state])|
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root: %{
        "data-element" => "timeline_item",
        "data-part" => "root",
        "data-state" => assigns.state
      },
      opposite: %{"data-part" => "opposite"},
      rail: %{"data-part" => "rail"},
      marker: %{"data-part" => "marker"},
      connector: %{"data-part" => "connector", "aria-hidden" => "true"},
      content: %{"data-part" => "content"},
      time: %{"data-part" => "time"},
      title: %{"data-part" => "title"},
      description: %{"data-part" => "description"},
      body: %{"data-part" => "body"}
    }
  end

  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  attr :state, :string,
    default: nil,
    values: [nil, "upcoming", "current", "completed"],
    doc:
      "The event's position relative to now. `nil` is the default and leaves the event without a state, `upcoming` marks a known future event, `current` marks the event in progress, and `completed` marks an event that has already happened."

  attr :datetime, :string,
    default: nil,
    doc:
      "The machine-readable date or time for the event. When set, the `:time` slot renders inside a `<time>` element with this value."

  attr :rest, :global, doc: "Additional HTML attributes on the list item."

  slot :opposite,
    doc:
      "Content on the other side of the rail, such as a date, time, badge, or version. It renders above the rail in a horizontal timeline."

  slot :marker,
    doc:
      "A custom marker, such as an icon, avatar, or status indicator. It keeps its own semantics; the default dot is decorative."

  slot :time,
    doc:
      "An inline timestamp. It renders in a `<time>` element when `datetime` is set, otherwise in a plain text element."

  slot :title, doc: "The event title."

  slot :description, doc: "Supporting text rendered under the title."

  slot :inner_block, doc: "Additional content rendered after the description."

  @impl true
  def render(assigns) do
    ~H"""
    <% opposite = render_slot(@opposite) %>
    <% marker = render_slot(@marker) %>
    <% time = render_slot(@time) %>
    <% title = render_slot(@title) %>
    <% description = render_slot(@description) %>
    <% body = render_slot(@inner_block) %>
    <% marker? = present?(marker) %>
    <li {@rest} {@flint_parts[:root]}>
      <div :if={present?(opposite)} {@flint_parts[:opposite]}>{opposite}</div>
      <div {@flint_parts[:rail]}>
        <span
          {@flint_parts[:marker]}
          data-filled={marker?}
          aria-hidden={if marker?, do: nil, else: "true"}
        >
          {marker}
        </span>
        <span {@flint_parts[:connector]} data-connector="start"></span>
        <span {@flint_parts[:connector]} data-connector="end"></span>
      </div>
      <div {@flint_parts[:content]}>
        <time :if={present?(time) and @datetime} datetime={@datetime} {@flint_parts[:time]}>
          {time}
        </time>
        <span :if={present?(time) and !@datetime} {@flint_parts[:time]}>{time}</span>
        <div :if={present?(title)} {@flint_parts[:title]}>{title}</div>
        <div :if={present?(description)} {@flint_parts[:description]}>{description}</div>
        <div :if={present?(body)} {@flint_parts[:body]}>{body}</div>
      </div>
    </li>
    """
  end

  defp present?(nil), do: false

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end
end
