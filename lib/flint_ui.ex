defmodule FlintUI do
  @moduledoc """
  FlintUI is a collection of accessible, base (unstyled) and styled UI components
  for Phoenix LiveView. To get started, see our [guides](introduction.html).
  """

  use Phoenix.Component
  # require FlintUI.API

  @components [
    {:accordion, [:open_accordion_item, :close_accordion_item, :toggle_accordion_item]},
    {:accordion_item, []},
    {:alert, [:close_alert]},
    {:avatar, []},
    {:avatar_group, []},
    {:badge, []},
    {:breadcrumbs, []},
    {:breadcrumbs_item, []},
    {:button, []},
    {:calendar, []},
    {:card, []},
    {:checkbox, []},
    {:checkbox_group, []},
    {:close_button, []},
    {:cluster, []},
    {:collapsible, [:open_collapsible, :close_collapsible, :toggle_collapsible]},
    {:color_swatch, []},
    {:container, []},
    {:copy_button, []},
    {:data_list, []},
    {:data_list_item, []},
    {:data_list_item_label, []},
    {:data_list_item_value, []},
    {:date, []},
    {:date_picker, [:open_date_picker, :close_date_picker, :toggle_date_picker]},
    {:drawer, [:open_drawer, :close_drawer, :toggle_drawer]},
    {:dropdown, [:open_dropdown, :close_dropdown, :toggle_dropdown]},
    {:dropdown_group, []},
    {:dropdown_header, []},
    {:dropdown_item, []},
    {:dropdown_separator, []},
    {:dropdown_sub, []},
    {:empty, []},
    {:field_group, []},
    {:file_upload, []},
    {:flag, []},
    {:group, []},
    {:header, []},
    {:heading, []},
    {:icon, []},
    {:indicator, []},
    {:input, []},
    {:intersect, []},
    {:item, []},
    {:item_group, []},
    {:kbd, []},
    {:known_date, []},
    {:label, []},
    {:list, []},
    {:loading, []},
    {:loading_text, []},
    {:menu_mark, []},
    {:modal, [:open_modal, :close_modal, :toggle_modal]},
    {:navbar, []},
    {:navbar_item, []},
    {:navbar_menu, []},
    {:navbar_menu_item, []},
    {:navlist, []},
    {:navlist_group, []},
    {:navlist_item, []},
    {:number, [:replay_number]},
    {:number_input, []},
    {:page_content, []},
    {:page_header, []},
    {:page_section, []},
    {:pagination, []},
    {:pin_input, []},
    {:popover, [:open_popover, :close_popover, :toggle_popover]},
    {:progress, []},
    {:progress_group, []},
    {:progress_ring, []},
    {:radio, []},
    {:radio_group, []},
    {:relative_time, []},
    {:scroll_area, [:scroll_to]},
    {:select, [:open_select, :close_select, :toggle_select, :set_select, :clear_select]},
    {:separator, []},
    {:shell, []},
    {:skeleton, []},
    {:slider, []},
    {:stack, []},
    {:switch, []},
    {:switch_group, []},
    {:table, []},
    {:tabs, [:select_tab]},
    {:text, []},
    {:textarea, []},
    {:timeline, []},
    {:timeline_item, []},
    {:toast, []},
    {:toaster, [:show_toast, :close_toast]},
    {:toggle, []},
    {:toggle_group, [:set_toggle_group]},
    {:tooltip, []}
  ]

  defmacro __using__(opts) do
    only = Keyword.get(opts, :only, :all)
    except = Keyword.get(opts, :except, [])
    prefix = Keyword.get(opts, :prefix)

    components =
      Enum.filter(@components, fn {name, _aux} ->
        if is_list(only), do: name in only, else: name not in except
      end)

    if prefix do
      calls =
        for {name, aux} <- components do
          quote do
            FlintUI.API.component(unquote(name), other: unquote(aux), prefix: unquote(prefix))
          end
        end

      quote do
        use Phoenix.Component
        require FlintUI.API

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
        unquote_splicing(calls)
      end
    else
      # Reuse the wrappers compiled into FlintUI.
      names =
        MapSet.new(
          [:sound_provider, :flash, :flash_group, :command] ++
            Enum.flat_map(components, fn {name, aux} -> [name | aux] end)
        )

      imports =
        for {name, arity} <- __MODULE__.__info__(:functions),
            MapSet.member?(names, name),
            do: {name, arity}

      quote do
        use Phoenix.Component
        import FlintUI, only: unquote(imports)
        import FlintUI.Helpers
      end
    end
  end

  @doc """
  Returns the names of the components registered by the library.
  """
  def components, do: Enum.map(@components, fn {name, _aux} -> name end)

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

  # Define this library's own components through the same code path consumers use.
  for {name, aux} <- @components do
    Code.eval_quoted(
      quote do
        require FlintUI.API
        FlintUI.API.component(unquote(name), other: unquote(aux))
      end,
      [],
      __ENV__
    )
  end

  ## Components

  @doc """
  Renders one CoreComponents-compatible flash message as a toast item.

  Use `flash_group/1` for the standard layout mount. This function keeps the
  CoreComponents `flash/1` contract for callers that render an individual
  message, such as a custom connection notice. It must sit inside a
  `FlintUI.toaster/1` (or the group) to be positioned and dismissed; outside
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
    <FlintUI.toast
      :if={message}
      id={@id}
      intent={flash_intent(@kind)}
      title={@title}
      role="alert"
      data-shadow=""
      {@rest}
    >
      {message}
    </FlintUI.toast>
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
    <FlintUI.toaster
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
          <FlintUI.toast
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
            Attempting to reconnect <FlintUI.icon name="fl-icon-loading" class="fl-animate-spin" />
          </FlintUI.toast>
          <FlintUI.toast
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
          </FlintUI.toast>
        <% true -> %>
      <% end %>
    </FlintUI.toaster>
    """
  end

  defp flash_intent(:error), do: "danger"
  defp flash_intent(:info), do: "info"
  defp flash_intent(:success), do: "success"
  defp flash_intent(:warning), do: "warning"
end
