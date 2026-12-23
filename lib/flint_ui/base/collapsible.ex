defmodule FlintUI.Base.Collapsible do
  @moduledoc """
  An interactive component that can show or hide content sections when triggered.

  ## Examples

    <FlintUI.Base.collapsible id="example-collapsible" open>
      <:trigger :let={attrs}>
        <button {attrs} class="my-custom-class">Toggle</button>
      </:trigger>
      <:content :let={attrs}>
        <div {attrs} class="my-content-class">
          <p>Hidden content</p>
        </div>
      </:content>
    </FlintUI.Base.collapsible>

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

  @flint_schema [
    parts: [
      root: [
        %{name: "id", value: "string", doc: "Unique component DOM id."},
        %{
          name: "phx-hook",
          value: "FlintUI.Collapsible",
          doc: "The JS hook that powers the component."
        },
        %{name: "[data-element]", value: "collapsible", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state."
        },
        %{name: "[data-animate]", value: "boolean", doc: "Present while the panel is animating."},
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when interactions are suppressed."
        },
        %{name: "[data-on-open]", value: "string", doc: "Server event pushed on open."},
        %{name: "[data-on-close]", value: "string", doc: "Server event pushed on close."},
        %{name: "[data-on-toggle]", value: "string", doc: "Server event pushed on toggle."},
        %{
          name: "[data-hidden-until-found]",
          value: "boolean",
          doc:
            "Present when `hidden_until_found` is set. The JS hook uses it to apply `hidden=\"until-found\"` when closing."
        }
      ],
      trigger: [
        %{name: "disabled", value: "boolean", doc: "Whether interactions are suppressed."},
        %{name: "[data-part]", value: "trigger", doc: "Identifies the trigger element."},
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state."
        },
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when trigger interactions are suppressed."
        },
        %{
          name: "type",
          value: "button",
          doc: "Prevents the trigger from submitting an enclosing form."
        },
        %{
          name: "aria-controls",
          value: "string",
          doc: "The ID of the controlled content element."
        },
        %{name: "aria-expanded", value: "true | false", doc: "Whether the content is expanded."},
        %{name: "aria-disabled", value: "true | false", doc: "Whether the trigger is disabled."}
      ],
      content: [
        %{name: "id", value: "string", doc: "Content element ID (derived from root id)."},
        %{
          name: "hidden",
          value: "true | \"until-found\"",
          doc: "Whether the content is hidden. `until-found` when `hidden_until_found` is set."
        },
        %{name: "[data-part]", value: "content", doc: "Identifies the content element."},
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state."
        },
        %{
          name: "[data-disabled]",
          value: "boolean",
          doc: "Present when interactions are suppressed."
        }
      ]
    ],
    states: [
      {"open", attr: "[data-state]", value: "open", doc: "The collapsible is expanded."},
      {"closed", attr: "[data-state]", value: "closed", doc: "The collapsible is collapsed."},
      {"animating", attr: "[data-animate]", doc: "Applied while the panel is animating."},
      {"disabled", attr: "[data-disabled]", doc: "The collapsible is disabled."}
    ]
  ]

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
  def commands do
    [
      %Meta.Command{
        name: "open",
        doc: "Opens the collapsible.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "close",
        doc: "Closes the collapsible.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "toggle",
        doc: "Toggles the collapsible.",
        result: "`open` boolean state."
      }
    ]
  end

  @impl true
  def events do
    [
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

  schema_attrs(:render,
    attrs: [
      %{name: :id, type: :string, required: true, doc: "Unique component DOM id."},
      %{
        name: :as,
        type: :string,
        default: "div",
        doc: "The HTML element to render the collapsible root as."
      },
      %{name: :open, type: :boolean, default: false, doc: "Initial open state."},
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc: "Whether the trigger interactions are suppressed."
      },
      %{
        name: :hidden_until_found,
        type: :boolean,
        default: false,
        doc:
          "Whether the content is hidden until it is found by the browser. When true, the content is marked with `hidden=\"until-found\"`\n      when collapsed, allowing browsers to find and automatically expand it when a search is performed."
      },
      %{
        name: :on_open,
        type: :string,
        default: nil,
        doc:
          "The event pushed to the server when the collapsible is opened.\n      The event will receive a map with the collapsible's `id` and `open` state."
      },
      %{
        name: :on_close,
        type: :string,
        default: nil,
        doc:
          "The event pushed to the server when the collapsible is closed.\n      The event will receive a map with the collapsible's `id` and `open` state."
      },
      %{
        name: :on_toggle,
        type: :string,
        default: nil,
        doc:
          "The event pushed to the server when the collapsible is toggled.\n      The event will receive a map with the collapsible's `id` and `open` state."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :trigger,
        required: true,
        doc: "The trigger. Render a native `<button>` and spread the provided attributes onto it."
      },
      %{name: :content, required: true, doc: "The content to show or hide."}
    ]
  )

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

      <FlintUI.Base.button phx-click={FlintUI.Base.open_collapsible("details")}>Open</FlintUI.Base.button>
  """
  def open_collapsible(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :collapsible, id, :open)
  end

  @doc """
  Closes the collapsible with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def close_collapsible(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :collapsible, id, :close)
  end

  @doc """
  Toggles the collapsible with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def toggle_collapsible(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :collapsible, id, :toggle)
  end
end
