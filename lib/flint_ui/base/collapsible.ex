defmodule FlintUI.Base.Collapsible do
  @moduledoc """
  An interactive component that can show or hide content sections when triggered.

  ## Examples

    <FlintUI.collapsible id="example-collapsible" open>
      <:trigger :let={attrs}>
        <button {attrs} class="my-custom-class">Toggle</button>
      </:trigger>
      <:content :let={attrs}>
        <div {attrs} class="my-content-class">
          <p>Hidden content</p>
        </div>
      </:content>
    </FlintUI.collapsible>

  Both slots receive a map of attributes for their part, which must be spread onto
  the element you render. The `:trigger` slot is expected to render a native
  `<button>`; the component supplies `type="button"` and the ARIA wiring.

  Toggling is client-side. Set `on_open`, `on_close` or `on_toggle` to push
  the resulting state to the server, or use `open_collapsible/2`, `close_collapsible/2`
  and `toggle_collapsible/2` to drive it from a `Phoenix.LiveView.JS` command.

  ## Guarding a close

  Before a user-initiated or JS-command close, the hook dispatches a cancelable
  `fl:collapsible:before-close` event on the root. Calling `preventDefault()`
  keeps the content open. Server-driven state changes do not dispatch it, so a
  patch can always close the content.

  ## Accessibility

  The trigger is a native `<button>`, exposed with an implicit `button` role. The
  component sets `aria-expanded` on it to convey the open/closed state, and
  `aria-controls` pointing at the content element.

  While collapsed, the content carries the native `hidden` attribute, which removes
  it from the accessibility tree and the tab order. With `hidden_until_found`, the
  content is hidden with `hidden="until-found"` instead; the browser's find-in-page
  can then reveal it and reopens the disclosure through a `beforematch` event.

  Give the trigger a meaningful accessible name in both states. The open/closed
  state is already announced through `aria-expanded`, so a label such as
  "Show more" / "Show less" is fine.

  ## Keyboard

  - `Enter` - toggles the disclosure.
  - `Space` - toggles the disclosure.
  """

  use FlintUI.Component

  @impl true
  def meta do
    %Meta{
      name: :collapsible,
      type: :action,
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
          description: "Unique component DOM id."
        },
        %Meta.PartAttr{
          name: "phx-hook",
          value: "FlintUI.Collapsible",
          description: "The JS hook that powers the component."
        },
        %Meta.PartAttr{
          name: "[data-element]",
          value: "collapsible",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the root element."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("open" | "closed"),
          description: "Current open/closed state."
        },
        %Meta.PartAttr{
          name: "[data-animate]",
          value: "boolean",
          description: "Present while the panel is animating."
        },
        %Meta.PartAttr{
          name: "[data-disabled]",
          value: "boolean",
          description: "Present when interactions are suppressed."
        },
        %Meta.PartAttr{
          name: "[data-on-open]",
          value: "string",
          description: "Server event pushed on open."
        },
        %Meta.PartAttr{
          name: "[data-on-close]",
          value: "string",
          description: "Server event pushed on close."
        },
        %Meta.PartAttr{
          name: "[data-on-toggle]",
          value: "string",
          description: "Server event pushed on toggle."
        },
        %Meta.PartAttr{
          name: "[data-hidden-until-found]",
          value: "boolean",
          description:
            "Present when `hidden_until_found` is set. The JS hook uses it to apply `hidden=\"until-found\"` when closing."
        }
      ],
      trigger: [
        %Meta.PartAttr{
          name: "disabled",
          value: "boolean",
          description: "Whether interactions are suppressed."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "trigger",
          description: "Identifies the trigger element."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("open" | "closed"),
          description: "Current open/closed state."
        },
        %Meta.PartAttr{
          name: "[data-disabled]",
          value: "boolean",
          description: "Present when trigger interactions are suppressed."
        },
        %Meta.PartAttr{
          name: "type",
          value: "button",
          description: "Prevents the trigger from submitting an enclosing form."
        },
        %Meta.PartAttr{
          name: "aria-controls",
          value: "string",
          description: "The ID of the controlled content element."
        },
        %Meta.PartAttr{
          name: "aria-expanded",
          value: "true | false",
          description: "Whether the content is expanded."
        },
        %Meta.PartAttr{
          name: "aria-disabled",
          value: "true | false",
          description: "Whether the trigger is disabled."
        }
      ],
      content: [
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "Content element ID (derived from root id)."
        },
        %Meta.PartAttr{
          name: "hidden",
          value: ~s(true | "until-found"),
          description:
            "Whether the content is hidden. `until-found` when `hidden_until_found` is set."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "content",
          description: "Identifies the content element."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("open" | "closed"),
          description: "Current open/closed state."
        },
        %Meta.PartAttr{
          name: "[data-disabled]",
          value: "boolean",
          description: "Present when interactions are suppressed."
        }
      ]
    ]
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{keys: "Enter", description: "Toggles the disclosure."},
      %Meta.Keyboard{keys: "Space", description: "Toggles the disclosure."}
    ]
  end

  @impl true
  def css_vars do
    [
      %Meta.CSSVar{
        name: "--_fl-collapsible-height",
        description:
          "Runtime-only natural scroll height of the content in pixels, published by the Presence animation engine."
      },
      %Meta.CSSVar{
        name: "--_fl-collapsible-width",
        description:
          "Runtime-only natural scroll width of the content in pixels, published by the Presence animation engine."
      }
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "fl:collapsible:open",
        source: :client,
        doc:
          "Client command event that opens the collapsible. Dispatch it with `open_collapsible/2` or `Phoenix.LiveView.JS.dispatch/3`. Carries no payload."
      },
      %Meta.Event{
        name: "fl:collapsible:close",
        source: :client,
        doc:
          "Client command event that closes the collapsible. Dispatch it with `close_collapsible/2` or `Phoenix.LiveView.JS.dispatch/3`. Carries no payload."
      },
      %Meta.Event{
        name: "fl:collapsible:toggle",
        source: :client,
        doc:
          "Client command event that toggles the collapsible. Dispatch it with `toggle_collapsible/2` or `Phoenix.LiveView.JS.dispatch/3`. Carries no payload."
      },
      %Meta.Event{
        name: "fl:collapsible:change",
        source: :client,
        doc:
          "Dispatched on the root whenever the state changes. Bubbles up the DOM. The event `detail` is a map with a `state` key (`\"open\"` or `\"closed\"`)."
      },
      %Meta.Event{
        name: "fl:collapsible:before-close",
        source: :client,
        doc:
          "Cancelable event dispatched on the root before a user-initiated or JS-command close. Call `preventDefault()` to keep the content open. Server-driven state changes do not dispatch it."
      }
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "open",
        description: "The collapsible is expanded.",
        selector: ~s([data-element="collapsible"][data-state="open"])
      },
      %Meta.State{
        name: "closed",
        description: "The collapsible is collapsed.",
        selector: ~s([data-element="collapsible"][data-state="closed"])
      },
      %Meta.State{
        name: "animating",
        description: "Applied while the panel is animating.",
        selector: ~s([data-element="collapsible"][data-animate])
      },
      %Meta.State{
        name: "disabled",
        description: "The collapsible is disabled.",
        selector: ~s([data-element="collapsible"][data-disabled])
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    state = if(assigns.open, do: "open", else: "closed")

    %{
      root: %{
        "id" => assigns.id,
        "phx-hook" => "FlintUI.Collapsible",
        "data-element" => "collapsible",
        "data-part" => "root",
        "data-disabled" => assigns.disabled,
        "data-state" => state,
        "data-on-open" => assigns.on_open,
        "data-on-close" => assigns.on_close,
        "data-on-toggle" => assigns.on_toggle,
        "data-hidden-until-found" => assigns.hidden_until_found
      },
      trigger: %{
        "type" => "button",
        "disabled" => assigns.disabled,
        "data-part" => "trigger",
        "data-disabled" => assigns.disabled,
        "data-state" => state,
        "aria-controls" => "#{assigns.id}-content",
        "aria-expanded" => to_string(assigns.open),
        "aria-disabled" => to_string(assigns.disabled)
      },
      content: %{
        "id" => "#{assigns.id}-content",
        "hidden" =>
          if(assigns.open,
            do: nil,
            else: if(assigns.hidden_until_found, do: "until-found", else: true)
          ),
        "data-part" => "content",
        "data-disabled" => assigns.disabled,
        "data-state" => state
      }
    }
  end

  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  attr :id, :string, required: true, doc: "Unique component DOM id."

  attr :as, :string,
    default: "div",
    doc: "The HTML element to render the collapsible root as."

  attr :open, :boolean, default: false, doc: "Initial open state."

  attr :disabled, :boolean,
    default: false,
    doc: "Whether the trigger interactions are suppressed."

  attr :hidden_until_found, :boolean,
    default: false,
    doc:
      "Whether the content is hidden until it is found by the browser. When true, the content is marked with `hidden=\"until-found\"`
      when collapsed, allowing browsers to find and automatically expand it when a search is performed."

  attr :on_open, :string,
    default: nil,
    doc: "The event pushed to the server when the collapsible is opened.
      The event will receive a map with the collapsible's `id` and `open` state."

  attr :on_close, :string,
    default: nil,
    doc: "The event pushed to the server when the collapsible is closed.
      The event will receive a map with the collapsible's `id` and `open` state."

  attr :on_toggle, :string,
    default: nil,
    doc: "The event pushed to the server when the collapsible is toggled.
      The event will receive a map with the collapsible's `id` and `open` state."

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :trigger,
    required: true,
    doc: "The trigger. Render a native `<button>` and spread the provided attributes onto it."

  slot :content, required: true, doc: "The content to show or hide."

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      {render_slot(@trigger, @flint_parts[:trigger])}
      {render_slot(@content, @flint_parts[:content])}
    </.dynamic_tag>
    """
  end

  ## JS Helpers

  @doc """
  Opens the collapsible with the given DOM id from a `Phoenix.LiveView.JS` command.

  The command targets the collapsible root, so it works from any element:

      <FlintUI.button phx-click={FlintUI.open_collapsible("details")}>Open</FlintUI.button>
  """
  def open_collapsible(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:collapsible:open", to: "##{id}")
  end

  @doc """
  Closes the collapsible with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def close_collapsible(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:collapsible:close", to: "##{id}")
  end

  @doc """
  Toggles the collapsible with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def toggle_collapsible(js \\ %JS{}, id) do
    JS.dispatch(js, "fl:collapsible:toggle", to: "##{id}")
  end
end
