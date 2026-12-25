defmodule FlintUI do
  @moduledoc """
  FlintUI is a collection of accessible, base (unstyled) and styled UI components
  for Phoenix LiveView.

    * `use FlintUI` imports the styled components compiled into `FlintUI.Styled`
      from the registry (`FlintUI.Registry`) and the templates in
      `priv/templates/styled` — the default choice.
    * `use FlintUI.Base` imports the headless base components compiled into
      `FlintUI.Base`, for full control over markup.

  `use FlintUI` expects the module to already have the Phoenix component setup
  (`use Phoenix.Component`, `use Phoenix.LiveView`, or `use Phoenix.LiveComponent`
  — the standard HTML helpers have it). It does not run the setup itself, because
  running it twice in one module warns.

  To get started, see our [guides](introduction.html).
  """

  use Phoenix.Component

  @doc """
  Imports the styled components, `FlintUI.Helpers`, and the
  CoreComponents-compatible helpers (`flash/1`, `flash_group/1`, `command/4..6`).

  Pass `only: [:button, :input]` or `except: [:calendar]` to import a subset.
  The module must already have the Phoenix component setup (see the moduledoc).
  """
  defmacro __using__(opts) do
    only = Keyword.get(opts, :only, :all)
    except = Keyword.get(opts, :except, [])

    components =
      Enum.filter(FlintUI.Registry.names(), fn name ->
        if is_list(only), do: name in only, else: name not in except
      end)

    imports =
      for {name, arity} <- FlintUI.Styled.__info__(:functions),
          name in components,
          do: {name, arity}

    quote do
      import FlintUI.Styled, only: unquote(imports)

      import FlintUI,
        only: [
          sound_provider: 1,
          flash: 1,
          flash_group: 1,
          command: 4,
          command: 5,
          command: 6
        ]

      import FlintUI.Helpers
    end
  end

  @doc """
  Dispatches a client command to a component instance.

  Accepts a `Phoenix.LiveView.JS` struct (template chain) or a
  `Phoenix.LiveView.Socket` (server handler). See `FlintUI.Command.dispatch/6`
  for the options.

      socket
      |> FlintUI.command(:select, "status", :set, %{value: "active"})
      |> FlintUI.command(:dropdown, "row-menu-42", :close)
  """
  def command(target, component, id, name, payload \\ %{}, opts \\ []) do
    FlintUI.Command.dispatch(target, component, id, name, payload, opts)
  end

  ## Components

  @doc """
  Renders one CoreComponents-compatible flash message as a toast item.

  Use `flash_group/1` for the standard layout mount. This function keeps the
  CoreComponents `flash/1` contract for callers that render an individual
  message, such as a custom connection notice. It must sit inside a
  [toaster](`FlintUI.Base.Toaster`) (or the group) to be positioned and dismissed; outside
  one it renders as an inline toast card.

  The default slot wins over the value in `flash`, matching CoreComponents.
  The root keeps `role="alert"` for compatibility.
  """
  attr(:id, :string, default: nil, doc: "The optional DOM id. Defaults to `flash-<kind>`.")

  attr(:flash, :map, default: %{}, doc: "The map of flash messages to display.")

  attr(:title, :string, default: nil)

  attr(:kind, :atom,
    values: [:info, :error, :success, :warning],
    doc: "The flash key and intent."
  )

  attr(:rest, :global, doc: "Additional HTML attributes for the toast root.")

  slot(:inner_block, doc: "The optional message, which wins over the flash map value.")

  def flash(assigns) do
    assigns = assign_new(assigns, :id, fn -> "flash-#{assigns.kind}" end)

    ~H"""
    <% message = render_slot(@inner_block) || Phoenix.Flash.get(@flash, @kind) %>
    <FlintUI.Base.toast
      :if={message}
      id={@id}
      intent={flash_intent(@kind)}
      title={@title}
      role="alert"
      data-shadow=""
      {@rest}
    >
      {message}
    </FlintUI.Base.toast>
    """
  end

  @doc """
  Renders the CoreComponents-compatible flash group.

  This is a drop-in replacement for `<.flash_group flash={@flash} />`: it
  renders `:info` and `:error` flash as toasts, keeps the default reconnect
  notices, and mounts the stack the programmatic toast API renders into.

  Pass a `:connection` slot to replace the two default reconnect notices.
  """
  attr(:flash, :map, required: true, doc: "The map of flash messages.")
  attr(:id, :string, default: "flash-group", doc: "The DOM id of the stack.")

  attr(:position, :string,
    values: ~w(top-start top-center top-end bottom-start bottom-center bottom-end),
    default: "top-end",
    doc: "The viewport anchor of the stack."
  )

  attr(:max, :integer, default: 4, doc: "How many toasts stay visible.")

  attr(:flash_durations, :map,
    default: %{},
    doc: "Optional auto-dismiss times for ordinary flash keys."
  )

  attr(:default_duration, :any,
    default: 5_000,
    doc:
      "Auto-dismiss time for toasts that do not set their own duration. `nil` keeps them until dismissed."
  )

  attr(:timer_bar, :boolean,
    default: true,
    doc: "Whether timed toasts render the faint countdown band. On by default."
  )

  attr(:swipe, :boolean,
    default: false,
    doc: "Whether dismissible toasts can be swiped away."
  )

  attr(:stack, :boolean,
    default: true,
    doc:
      "Collapses the idle stack into a deck and fans it out on hover or focus. Set `false` for the flat list."
  )

  attr(:connection_toasts, :boolean,
    default: true,
    doc: "Whether to render the default reconnect notices."
  )

  attr(:rest, :global, doc: "Additional HTML attributes for the stack.")

  slot(:connection,
    doc:
      "Replaces the default reconnect notices. The slot content is rendered inside the toaster."
  )

  def flash_group(assigns) do
    ~H"""
    <FlintUI.Base.toaster
      id={@id}
      flash={@flash}
      flash_keys={[:info, :error]}
      flash_durations={@flash_durations}
      default_duration={@default_duration}
      timer_bar={@timer_bar}
      swipe={@swipe}
      stack={@stack}
      max={@max}
      position={@position}
      {@rest}
    >
      <%= cond do %>
        <% @connection != [] -> %>
          {render_slot(@connection)}
        <% @connection_toasts -> %>
          <FlintUI.Base.toast
            id="client-error"
            intent="danger"
            title="We can't find the internet"
            data-shadow=""
            hide_on_dismiss
            hidden
            phx-disconnected={
              Phoenix.LiveView.JS.remove_attribute("hidden", to: "#client-error")
              |> Phoenix.LiveView.JS.show(to: "#client-error")
            }
            phx-connected={
              Phoenix.LiveView.JS.hide(to: "#client-error")
              |> Phoenix.LiveView.JS.set_attribute({"hidden", ""}, to: "#client-error")
            }
          >
            Attempting to reconnect
            <FlintUI.Base.icon name="fl-icon-loading" class="fl-animate-spin" />
          </FlintUI.Base.toast>
          <FlintUI.Base.toast
            id="server-error"
            intent="danger"
            title="Something went wrong!"
            data-shadow=""
            hide_on_dismiss
            hidden
            phx-disconnected={
              Phoenix.LiveView.JS.remove_attribute("hidden", to: "#server-error")
              |> Phoenix.LiveView.JS.show(to: "#server-error")
            }
            phx-connected={
              Phoenix.LiveView.JS.hide(to: "#server-error")
              |> Phoenix.LiveView.JS.set_attribute({"hidden", ""}, to: "#server-error")
            }
          >
            Hang in there while we get back on track
          </FlintUI.Base.toast>
        <% true -> %>
      <% end %>
    </FlintUI.Base.toaster>
    """
  end

  @doc """
  Mounts the opt-in interface sound provider.

  Renders a hidden element carrying the `FlintUI.Sound` hook, which listens
  document-wide for `data-sound-*` cues. Mount it once in a shared layout,
  after registering the sound hooks (`mix flint.setup --sound`):

      <FlintUI.sound_provider theme="soft" />

  Sound is opt-in per cue: elements opt in with attributes such as
  `data-sound-click` or `data-sound-hover`, and the provider's `enabled`
  flag gates everything.
  """
  attr :id, :string, default: "flint-sound-provider", doc: "The DOM id of the provider element."

  attr :enabled, :boolean,
    default: true,
    doc: "Whether interface sounds play. Defaults to true; set false to mute everything."

  attr :theme, :string,
    values: ~w(default soft mechanical glass),
    default: "default",
    doc: "The synthesis theme."

  attr :volume, :float,
    default: nil,
    doc: "Optional master volume between 0.0 and 1.0."

  attr :reduced_motion, :string,
    values: ~w(allow mute),
    default: "mute",
    doc: "Whether cues still play when the user prefers reduced motion."

  attr :rest, :global, doc: "Additional HTML attributes for the provider element."

  def sound_provider(assigns) do
    ~H"""
    <span
      id={@id}
      phx-hook="FlintUI.Sound"
      data-sound-enabled={to_string(@enabled)}
      data-sound-theme={@theme}
      data-sound-volume={@volume}
      data-sound-reduced-motion={@reduced_motion}
      hidden
      {@rest}
    ></span>
    """
  end

  defp flash_intent(:error), do: "danger"
  defp flash_intent(:info), do: "info"
  defp flash_intent(:success), do: "success"
  defp flash_intent(:warning), do: "warning"
end
