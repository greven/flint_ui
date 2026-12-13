defmodule FlintUI.Base.Timeline do
  @moduledoc """
  Shows a sequence of events in the order they happened.

  The timeline is an ordered list. Each event is a `FlintUI.timeline_item` with
  its own marker and content:

      <FlintUI.timeline label="Order history">
        <FlintUI.timeline_item state="completed">
          <:opposite><time datetime="2025-03-15">Mar 15</time></:opposite>
          <:title>Order placed</:title>
          <:description>We received your order.</:description>
        </FlintUI.timeline_item>
        <FlintUI.timeline_item state="current">
          <:opposite><time datetime="2025-03-22">Mar 22</time></:opposite>
          <:title>Order shipped</:title>
          <:description>Your package left the warehouse.</:description>
        </FlintUI.timeline_item>
      </FlintUI.timeline>

  Write events oldest first. The list keeps that order; the component does not
  sort by `datetime`.

  ## Layout

  `orientation` switches between `vertical` (the default) and `horizontal`.
  In a vertical timeline the rail runs down the list; in a horizontal timeline
  it runs across the row, with opposite content above it and the main content
  below. Each horizontal item starts at its marker, so the text reads
  left-aligned rather than centered under the rail.

  `marker_placement` controls which side of the event the marker sits on:

    * `start` (the default) puts the marker before the content.
    * `end` puts the marker after the content.
    * `alternate` switches sides item by item, so the rail runs down the middle
      of a wide timeline.

  `marker_alignment` controls where the marker sits along the item:

    * `start` (the default) centers it on the event's first line.
    * `center` centers it on the item's full height and runs the connector
      behind it.

  `marker_placement` and `marker_alignment` apply to the vertical layout. A
  horizontal timeline always puts the marker on its rail between the opposite
  and main content.

  In a horizontal timeline, `content_alignment` aligns each event against its
  marker: `start` puts the marker at the start of the content, `center` centers
  both, and `end` puts the marker at the end.

  ## Opposite content

  Use an item's `:opposite` slot for content on the other side of the rail,
  usually a date, time, badge, or version. The main content holds the event
  itself:

      <FlintUI.timeline>
        <FlintUI.timeline_item>
          <:opposite><time datetime="2025-03-15">Mar 15</time></:opposite>
          <:title>Project kickoff</:title>
        </FlintUI.timeline_item>
      </FlintUI.timeline>

  The opposite content stays before the rail and the main content in the
  document, so the reading order is the same no matter which side each item
  sits on.

  ## Accessibility

  The root is a native `<ol>` and each event is a native `<li>`, so the position
  and count are announced from the document structure. Give the list a name with
  `label` when the page carries more than one timeline.

  The marker and connector are decorative and hidden from assistive technology
  unless the marker slot holds content. A custom marker keeps its own semantics;
  give an image meaningful alt text when it carries information.

  A timestamp renders in a native `<time>` element when the item sets
  `datetime`, so assistive technology and machine readers get the
  machine-readable value while the visible label can stay informal.

  ## Keyboard

  The timeline adds no keyboard behavior. Links and buttons inside its items
  keep their native behavior.
  """

  use FlintUI.Component

  @impl true
  def meta do
    %Meta{
      name: :timeline,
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
          value: "timeline",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the ordered list of events."
        },
        %Meta.PartAttr{
          name: "[data-orientation]",
          value: ~s("vertical" | "horizontal"),
          description: "The layout direction of the events, for styling."
        },
        %Meta.PartAttr{
          name: "[data-marker-placement]",
          value: ~s("start" | "end" | "alternate"),
          description: "Which side of the content the markers sit on, for styling."
        },
        %Meta.PartAttr{
          name: "[data-marker-alignment]",
          value: ~s("start" | "center"),
          description: "Where the markers sit along each item, for styling."
        },
        %Meta.PartAttr{
          name: "[data-content-alignment]",
          value: ~s("start" | "center" | "end"),
          description:
            "How opposite and main content align in a horizontal timeline, for styling."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible name of the timeline, set from `label`."
        }
      ]
    ]
  end

  @impl true
  def build_attrs(assigns) do
    root = %{
      "data-element" => "timeline",
      "data-part" => "root",
      "data-orientation" => assigns.orientation,
      "data-marker-placement" => assigns.marker_placement,
      "data-marker-alignment" => assigns.marker_alignment,
      "data-content-alignment" => assigns.content_alignment
    }

    root = if assigns.label, do: Map.put(root, "aria-label", assigns.label), else: root

    %{root: root}
  end

  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  attr :orientation, :string,
    default: "vertical",
    values: ~w(vertical horizontal),
    doc:
      "The layout direction of the events. `vertical` stacks them and `horizontal` lays them out in a row."

  attr :marker_placement, :string,
    default: "start",
    values: ~w(start end alternate),
    doc:
      "Which side of the event content the marker sits on in a vertical timeline. `alternate` switches sides item by item so the rail runs down the middle."

  attr :marker_alignment, :string,
    default: "start",
    values: ~w(start center),
    doc:
      "Where the marker sits along a vertical item. `start` centers it on the event's first line and `center` centers it on the event's full height."

  attr :content_alignment, :string,
    default: "start",
    values: ~w(start center end),
    doc:
      "How a horizontal event aligns with its marker. `start` puts the marker at the start of the content, `center` centers both, and `end` puts the marker at the end."

  attr :label, :string,
    default: nil,
    doc:
      "An accessible name for the timeline. Set it when the page carries more than one timeline."

  attr :rest, :global, doc: "Additional HTML attributes on the list."

  slot :inner_block, required: true, doc: "The timeline items, oldest first."

  @impl true
  def render(assigns) do
    ~H"""
    <ol {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </ol>
    """
  end
end
