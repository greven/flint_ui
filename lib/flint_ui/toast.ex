defmodule FlintUI.Toast do
  @moduledoc """
  Server API for toast notifications.

  Toasts are Phoenix flash entries under a reserved key. `put_toast/3` therefore
  survives navigation and controller redirects, and a running toast is cleared
  with LiveView's built-in `lv:clear-flash` event, so no `handle_event/3` is
  needed to dismiss it.

  Mount the stack once in the layout:

      <FlintUI.Base.toaster flash={@flash} />

  Then send a toast from a LiveView:

      def handle_event("save", _params, socket) do
        {:noreply,
         socket
         |> assign(:saved, true)
         |> FlintUI.Toast.put_toast("Changes saved", intent: :success)}
      end

  From a controller:

      conn
      |> FlintUI.Toast.put_toast("Profile updated", intent: :success)
      |> redirect(to: ~p"/profile")

  ## Options

    * `:id` - a stable id used by `update_toast/3` and `clear_toast/2`.
      Generated when omitted. It must match `[A-Za-z0-9][A-Za-z0-9_-]{0,63}`.
    * `:intent` - `:neutral` (default), `:info`, `:success`, `:warning`,
      `:danger`, or `:loading`. It selects the icon, role, and tone.
    * `:title` - a short heading above the message.
    * `:duration` - auto-dismiss time in milliseconds. Defaults to the
      toaster's `default_duration` (`5_000` unless set); `nil` or `0` keeps the
      toast until it is cleared or dismissed.
    * `:dismissible` - whether to render the close button. Defaults to `true`.
    * `:variant` - `:surface` (default), `:soft`, `:outline`, or `:solid`.
    * `:color` - a semantic role or palette hue that overrides the intent
      tone. Raw CSS colors are only available on the styled `toast` wrapper.
    * `:icon` - a lucide class name, `false` to hide the default icon, or
      `nil` for the intent icon. The default icon only renders on the tinted
      and filled variants; `surface` hides it so its edge carries the intent.
    * `:progress` - `0..100`, `:indeterminate`, or `nil`. Renders a native
      progress bar for loading and async jobs.
    * `:action` / `:actions` - one action map or a list. An action has a
      `:label` and either an `:event` with optional `:params`, a link
      (`:href`, `:navigate`, or `:patch`), or neither (dismiss-only). Event
      actions dismiss the toast by default; set `dismiss: false` to keep it.
      `:position` is `:below` (default) or `:inline` for a title-row action;
      `:variant` is a button variant such as `:solid` or `:ghost`.
    * `:on_dismiss` - `%{event: "event_name", params: %{}}`. The hook pushes
      the event with `%{id: id, reason: reason}` when the toast goes away.

  ## Flash compatibility

  Ordinary `put_flash/3` calls keep working: the toaster renders `:info` and
  `:error` by default, and `<FlintUI.flash_group flash={@flash} />` is a
  drop-in replacement for the CoreComponents group. Toasts live under keys
  prefixed with `flint_toast:` so they never collide with ordinary flash.

  ## Limits

  Flash rides in the session cookie, which is about 4 KB. Keep messages,
  titles, and action params short. Toasts are richer than flash but they are
  still notifications, not a data channel. Rich HEEx content belongs in the
  toaster's custom slot, which is regular server-rendered markup. Toasts set
  with `put_toast/3` must be sent from the LiveView itself; a LiveComponent's
  flash is not rendered by the layout.
  """

  @prefix "flint_toast:"
  @intents ~w(neutral info success warning danger loading)
  @variants ~w(surface soft outline solid)
  @action_variants ~w(solid soft subtle surface outline ghost link)
  @action_positions ~w(below inline)
  @roles ~w(primary neutral info success warning danger inherit)
  @version 1
  @default_duration :default
  @id_format ~r/^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/

  @doc "The reserved flash key prefix for toast entries."
  def prefix, do: @prefix

  @doc "The accepted intent values."
  def intents, do: @intents

  @doc "The accepted variant values."
  def variants, do: @variants

  @doc "The accepted tone roles."
  def roles, do: @roles

  @doc "The accepted position values for the toaster."
  def positions, do: ~w(top-start top-center top-end bottom-start bottom-center bottom-end)

  @doc """
  Puts a toast into the flash.

  Accepts a `Phoenix.LiveView.Socket` or a `Plug.Conn`. Returns the updated
  socket or connection. See the module documentation for options.
  """
  def put_toast(socket_or_conn, message, opts \\ []) do
    opts = validate_opts!(opts)
    id = options_id(opts)
    key = key(id)

    seq =
      case existing_payload(socket_or_conn, key) do
        nil -> System.unique_integer([:monotonic, :positive])
        payload -> payload["seq"] || System.unique_integer([:monotonic, :positive])
      end

    if is_nil(message) and is_nil(Keyword.get(opts, :title)) do
      raise ArgumentError, "a toast needs a message or a title"
    end

    payload =
      @version
      |> base_payload(id, seq)
      |> Map.merge(payload_from_opts(message, opts))
      |> JSON.encode!()

    put_entry(socket_or_conn, key, payload)
  end

  @doc """
  Updates the toast with `id`, preserving its position.

  Options are merged over the existing entry. A missing id creates a new toast
  with that id, so a late async resolution is harmless.
  """
  def update_toast(socket_or_conn, id, opts \\ []) do
    id = validate_id!(id)
    opts = validate_opts!(opts)
    key = key(id)

    existing =
      case existing_payload(socket_or_conn, key) do
        nil ->
          %{}

        payload ->
          %{
            message: payload["message"],
            title: payload["title"],
            intent: payload["intent"],
            duration: payload["duration"],
            dismissible: payload["dismissible"],
            variant: payload["variant"],
            color: payload["color"],
            icon: payload["icon"],
            progress: payload["progress"],
            actions: payload["actions"],
            on_dismiss: payload["on_dismiss"],
            seq: payload["seq"]
          }
      end

    existing =
      if Keyword.has_key?(opts, :action) or Keyword.has_key?(opts, :actions) do
        Map.delete(existing, :actions)
      else
        existing
      end

    merged = Map.merge(existing, Map.new(opts))
    seq = existing[:seq] || System.unique_integer([:monotonic, :positive])
    message = Map.get(merged, :message) || Keyword.get(opts, :message)

    if is_nil(message) and is_nil(Map.get(merged, :title)) do
      raise ArgumentError, "a toast needs a message or a title"
    end

    payload =
      @version
      |> base_payload(id, seq)
      |> Map.merge(payload_from_opts(message, Map.to_list(merged)))
      |> JSON.encode!()

    put_entry(socket_or_conn, key, payload)
  end

  @doc """
  Clears the toast with `id`. Removing an absent toast is a no-op.
  """
  def clear_toast(socket_or_conn, id) do
    clear_entry(socket_or_conn, key(validate_id!(id)))
  end

  @doc """
  Clears every toast entry, leaving ordinary `:info`/`:error` flash alone.
  """
  def clear_toasts(socket_or_conn) do
    socket_or_conn
    |> flash()
    |> Map.keys()
    |> Enum.filter(&toast_key?/1)
    |> Enum.reduce(socket_or_conn, fn key, acc -> clear_entry(acc, key) end)
  end

  @doc false
  # Normalizes the flash map into the list the toaster renders. Standard flash
  # entries come first, in their configured order, followed by toast entries in
  # sequence order. Invalid entries are skipped rather than crashing a layout.
  def entries(flash, opts \\ []) when is_map(flash) do
    flash_keys = normalize_flash_keys(Keyword.get(opts, :flash_keys, [:info, :error]))
    durations = normalize_durations(Keyword.get(opts, :flash_durations, %{}))

    entries =
      flash
      |> Enum.map(fn {key, value} -> {to_string(key), value} end)

    standard =
      entries
      |> Enum.filter(fn {key, _value} -> standard_key?(key, flash_keys) end)
      |> Enum.sort_by(fn {key, _value} -> standard_order(key, flash_keys) end)
      |> Enum.with_index()
      |> Enum.flat_map(fn {{key, value}, index} ->
        case standard_entry(key, value, index, durations) do
          nil -> []
          entry -> [entry]
        end
      end)

    toasts =
      entries
      |> Enum.filter(fn {key, _value} -> toast_key?(key) end)
      |> Enum.flat_map(fn {key, value} -> toast_entry(key, value) end)
      |> Enum.sort_by(& &1.seq)

    standard ++ toasts
  end

  ## Entry decoding

  defp toast_entry(key, value) do
    case decode_payload(value) do
      {:ok, payload} ->
        id = payload["id"]
        message = payload["message"]
        title = payload["title"]

        cond do
          not is_binary(id) or not Regex.match?(@id_format, id) ->
            warn("invalid toast id in #{inspect(key)}")
            []

          is_nil(message) and is_nil(title) ->
            warn("toast #{inspect(key)} has no title or message")
            []

          true ->
            [
              %{
                id: id,
                dom_id: dom_id(id),
                flash_key: key,
                seq: integer(payload["seq"]) || 0,
                intent: payload["intent"],
                title: title,
                message: message,
                duration: payload["duration"],
                dismissible: payload["dismissible"] != false,
                variant: payload["variant"],
                color: payload["color"],
                icon: payload["icon"],
                show_icon: if(payload["icon"] == false, do: false, else: nil),
                progress: payload["progress"],
                actions: payload["actions"] || [],
                on_dismiss: payload["on_dismiss"],
                dismiss_params: (payload["on_dismiss"] && payload["on_dismiss"].params) || %{},
                hide_on_dismiss: false
              }
            ]
        end

      :error ->
        warn("invalid toast payload under #{inspect(key)}")
        []
    end
  end

  defp standard_entry(key, value, index, durations) do
    message = standard_message(value)

    cond do
      is_nil(message) ->
        warn("flash #{inspect(key)} is not a string; skipping it")
        nil

      true ->
        intent = intent_for_flash_key(key)
        id = "flash-" <> key

        %{
          id: id,
          dom_id: dom_id(id),
          flash_key: key,
          seq: index,
          intent: intent,
          title: nil,
          message: message,
          duration: Map.get(durations, key),
          dismissible: true,
          variant: "surface",
          color: nil,
          icon: nil,
          show_icon: nil,
          progress: nil,
          actions: [],
          on_dismiss: nil,
          dismiss_params: %{},
          hide_on_dismiss: false
        }
    end
  end

  defp standard_message(value) when is_binary(value), do: value
  defp standard_message({:safe, _} = value), do: value
  defp standard_message(_value), do: nil

  defp decode_payload(value) when is_binary(value) do
    case JSON.decode(value) do
      {:ok, %{"v" => @version} = payload} when is_map(payload) ->
        case normalize_payload(payload) do
          {:ok, payload} -> {:ok, payload}
          :error -> :error
        end

      {:ok, %{"v" => version}} ->
        warn("unsupported toast payload version #{inspect(version)}")
        :error

      {:ok, _other} ->
        :error

      {:error, _} ->
        :error
    end
  end

  defp decode_payload(_value), do: :error

  defp normalize_payload(payload) do
    intent = normalize_enum(payload["intent"] || "neutral", @intents)
    variant = normalize_enum(payload["variant"] || "surface", @variants)
    duration = normalize_duration(payload["duration"])
    progress = normalize_progress(payload["progress"])
    actions = normalize_actions(payload["actions"])
    on_dismiss = normalize_on_dismiss(payload["on_dismiss"])

    cond do
      is_nil(intent) ->
        :error

      is_nil(variant) ->
        :error

      duration == :error ->
        :error

      progress == :error ->
        :error

      actions == :error ->
        :error

      on_dismiss == :error ->
        :error

      true ->
        {:ok,
         %{
           "id" => payload["id"],
           "seq" => payload["seq"],
           "intent" => intent,
           "title" => string_or_nil(payload["title"]),
           "message" => string_or_nil(payload["message"]),
           "duration" => duration,
           "dismissible" => payload["dismissible"] != false,
           "variant" => variant,
           "color" => normalize_color(payload["color"]),
           "icon" => normalize_icon(payload["icon"]),
           "progress" => progress,
           "actions" => actions,
           "on_dismiss" => on_dismiss
         }}
    end
  end

  defp normalize_actions(nil), do: []

  defp normalize_actions(actions) when is_list(actions) do
    Enum.reduce_while(actions, [], fn action, acc ->
      case normalize_action(action) do
        {:ok, action} -> {:cont, acc ++ [action]}
        :error -> {:halt, :error}
      end
    end)
  end

  defp normalize_actions(_actions), do: :error

  defp normalize_action(action) when is_map(action) do
    label = action["label"]

    if is_binary(label) and label != "" do
      {:ok,
       %{
         label: label,
         event: string_or_nil(action["event"]),
         params: normalize_params(action["params"]),
         href: string_or_nil(action["href"]),
         navigate: string_or_nil(action["navigate"]),
         patch: string_or_nil(action["patch"]),
         variant: normalize_enum(action["variant"] || "ghost", @action_variants) || "ghost",
         position: normalize_enum(action["position"] || "below", @action_positions) || "below",
         dismiss: action["dismiss"] != false
       }}
    else
      :error
    end
  end

  defp normalize_action(_action), do: :error

  defp normalize_on_dismiss(nil), do: nil

  defp normalize_on_dismiss(on_dismiss) when is_map(on_dismiss) do
    event = on_dismiss["event"]

    if is_binary(event) and event != "" do
      %{event: event, params: normalize_params(on_dismiss["params"])}
    else
      :error
    end
  end

  defp normalize_on_dismiss(_on_dismiss), do: :error

  defp normalize_params(params) when is_map(params), do: params
  defp normalize_params(nil), do: %{}
  defp normalize_params(_params), do: %{}

  defp normalize_enum(value, values) when is_atom(value),
    do: normalize_enum(Atom.to_string(value), values)

  defp normalize_enum(value, values) when is_binary(value) do
    if value in values, do: value, else: nil
  end

  defp normalize_enum(_value, _values), do: nil

  defp normalize_color(nil), do: nil

  defp normalize_color(value) when is_binary(value) do
    if value in @roles or value in FlintUI.Palette.hue_names() or
         value in FlintUI.Palette.extra_hue_names() do
      value
    else
      nil
    end
  end

  defp normalize_color(_value), do: nil

  defp normalize_icon(false), do: false
  defp normalize_icon(value) when is_binary(value), do: value
  defp normalize_icon(_value), do: nil

  defp string_or_nil(value) when is_binary(value), do: value
  defp string_or_nil(_value), do: nil

  defp normalize_duration(nil), do: nil
  defp normalize_duration(0), do: nil
  defp normalize_duration(""), do: nil
  defp normalize_duration("default"), do: :default
  defp normalize_duration(:default), do: :default

  defp normalize_duration(value) when is_integer(value) and value > 0, do: value
  defp normalize_duration(_value), do: :error

  defp normalize_progress(nil), do: nil
  defp normalize_progress("indeterminate"), do: :indeterminate
  defp normalize_progress(:indeterminate), do: :indeterminate

  defp normalize_progress(value) when is_integer(value) and value >= 0 and value <= 100,
    do: value

  defp normalize_progress(_value), do: :error

  defp integer(value) when is_integer(value), do: value
  defp integer(_value), do: nil

  ## Payload building

  defp base_payload(version, id, seq) do
    %{
      "v" => version,
      "id" => id,
      "seq" => seq
    }
  end

  defp payload_from_opts(message, opts) do
    actions = actions_from_opts(opts)

    %{
      "intent" => normalize_intent!(Keyword.get(opts, :intent, :neutral)),
      "title" => normalize_string!(Keyword.get(opts, :title), :title),
      "message" => normalize_string!(message, :message),
      "duration" => duration_from_opts(Keyword.get(opts, :duration, @default_duration)),
      "dismissible" => boolean!(Keyword.get(opts, :dismissible, true), :dismissible),
      "variant" => normalize_variant!(Keyword.get(opts, :variant, :surface)),
      "color" => normalize_color_opt!(Keyword.get(opts, :color)),
      "icon" => normalize_icon!(Keyword.get(opts, :icon)),
      "progress" => progress_from_opts(Keyword.get(opts, :progress)),
      "actions" => actions,
      "on_dismiss" => on_dismiss_from_opts(Keyword.get(opts, :on_dismiss))
    }
  end

  defp actions_from_opts(opts) do
    actions = Keyword.get(opts, :actions) || List.wrap(Keyword.get(opts, :action))

    Enum.map(actions, fn
      action when is_list(action) -> normalize_action_opt!(Map.new(action))
      action when is_map(action) -> normalize_action_opt!(action)
      other -> raise ArgumentError, "invalid toast action: #{inspect(other)}"
    end)
  end

  defp normalize_action_opt!(action) do
    label = get_opt(action, :label)

    unless is_binary(label) and label != "" do
      raise ArgumentError, "a toast action needs a non-empty :label"
    end

    event = normalize_event(get_opt(action, :event))
    href = get_opt(action, :href)
    navigate = get_opt(action, :navigate)
    patch = get_opt(action, :patch)
    links = Enum.reject([href, navigate, patch], &is_nil/1)

    cond do
      not is_nil(event) and not is_binary(event) ->
        raise ArgumentError, "a toast action :event must be a string"

      not is_nil(event) and links != [] ->
        raise ArgumentError, "a toast action is either an event or a link, not both"

      length(links) > 1 ->
        raise ArgumentError, "a toast link action takes only one of :href, :navigate, :patch"

      Enum.any?(links, &(not is_binary(&1))) ->
        raise ArgumentError, "toast link destinations must be strings"

      true ->
        %{
          "label" => label,
          "event" => event,
          "params" => normalize_params(get_opt(action, :params)),
          "href" => href,
          "navigate" => navigate,
          "patch" => patch,
          "variant" => normalize_action_variant!(get_opt(action, :variant)),
          "position" => normalize_action_position!(get_opt(action, :position)),
          "dismiss" => boolean!(get_opt(action, :dismiss, true), :action_dismiss)
        }
    end
  end

  defp on_dismiss_from_opts(nil), do: nil

  defp on_dismiss_from_opts(on_dismiss) when is_list(on_dismiss) do
    on_dismiss_from_opts(Map.new(on_dismiss))
  end

  defp on_dismiss_from_opts(on_dismiss) when is_map(on_dismiss) do
    event = normalize_event(get_opt(on_dismiss, :event))

    unless is_binary(event) and event != "" do
      raise ArgumentError, "toast :on_dismiss needs a string :event"
    end

    %{"event" => event, "params" => normalize_params(get_opt(on_dismiss, :params))}
  end

  defp on_dismiss_from_opts(other) do
    raise ArgumentError, "invalid toast :on_dismiss: #{inspect(other)}"
  end

  defp normalize_intent!(intent) when is_atom(intent),
    do: normalize_intent!(Atom.to_string(intent))

  defp normalize_intent!(intent) when is_binary(intent) do
    if intent in @intents do
      intent
    else
      raise ArgumentError,
            "invalid toast intent #{inspect(intent)}; expected one of #{Enum.join(@intents, ", ")}"
    end
  end

  defp normalize_variant!(variant) when is_atom(variant),
    do: normalize_variant!(Atom.to_string(variant))

  defp normalize_variant!(variant) when is_binary(variant) do
    if variant in @variants do
      variant
    else
      raise ArgumentError,
            "invalid toast variant #{inspect(variant)}; expected one of #{Enum.join(@variants, ", ")}"
    end
  end

  defp normalize_color_opt!(nil), do: nil

  defp normalize_color_opt!(color) when is_binary(color) do
    if normalize_color(color) do
      color
    else
      raise ArgumentError,
            "invalid toast color #{inspect(color)}; expected a semantic role or palette hue"
    end
  end

  defp normalize_color_opt!(color) do
    raise ArgumentError, "invalid toast color #{inspect(color)}"
  end

  defp normalize_icon!(nil), do: nil
  defp normalize_icon!(false), do: false

  defp normalize_icon!(icon) when is_binary(icon) do
    if icon == "" do
      raise ArgumentError, "toast :icon cannot be an empty string"
    else
      icon
    end
  end

  defp normalize_icon!(icon), do: raise(ArgumentError, "invalid toast :icon #{inspect(icon)}")

  defp normalize_string!(nil, _name), do: nil

  defp normalize_string!(value, _name) when is_binary(value), do: value

  defp normalize_string!(value, name) do
    raise ArgumentError, "toast #{inspect(name)} must be a string, got: #{inspect(value)}"
  end

  defp normalize_action_variant!(nil), do: "ghost"

  defp normalize_action_variant!(value) when is_atom(value),
    do: normalize_action_variant!(Atom.to_string(value))

  defp normalize_action_variant!(value) when is_binary(value) do
    if value in @action_variants do
      value
    else
      raise ArgumentError,
            "invalid toast action variant #{inspect(value)}; expected one of #{Enum.join(@action_variants, ", ")}"
    end
  end

  defp normalize_action_variant!(value),
    do: raise(ArgumentError, "invalid toast action variant #{inspect(value)}")

  defp normalize_action_position!(nil), do: "below"

  defp normalize_action_position!(value) when is_atom(value),
    do: normalize_action_position!(Atom.to_string(value))

  defp normalize_action_position!(value) when is_binary(value) do
    if value in @action_positions do
      value
    else
      raise ArgumentError,
            "invalid toast action position #{inspect(value)}; expected one of #{Enum.join(@action_positions, ", ")}"
    end
  end

  defp normalize_action_position!(value),
    do: raise(ArgumentError, "invalid toast action position #{inspect(value)}")

  defp duration_from_opts(nil), do: nil
  defp duration_from_opts(0), do: nil
  defp duration_from_opts(:default), do: :default

  defp duration_from_opts(value) when is_integer(value) and value > 0, do: value

  defp duration_from_opts(value),
    do:
      raise(
        ArgumentError,
        "toast :duration must be a positive integer, :default, or nil, got: #{inspect(value)}"
      )

  defp progress_from_opts(nil), do: nil
  defp progress_from_opts(:indeterminate), do: :indeterminate
  defp progress_from_opts("indeterminate"), do: :indeterminate

  defp progress_from_opts(value) when is_integer(value) and value >= 0 and value <= 100,
    do: value

  defp progress_from_opts(value),
    do:
      raise(
        ArgumentError,
        "toast :progress must be 0..100, :indeterminate, or nil, got: #{inspect(value)}"
      )

  defp boolean!(value, _name) when is_boolean(value), do: value

  defp boolean!(value, name),
    do: raise(ArgumentError, "toast #{inspect(name)} must be a boolean, got: #{inspect(value)}")

  defp normalize_event(event) when is_atom(event) and not is_nil(event), do: Atom.to_string(event)
  defp normalize_event(event), do: event

  defp get_opt(map, key, default \\ nil) do
    case Map.fetch(map, key) do
      {:ok, value} -> value
      :error -> Map.get(map, Atom.to_string(key), default)
    end
  end

  defp options_id(opts) do
    case Keyword.get(opts, :id) do
      nil -> generate_id()
      id -> validate_id!(id)
    end
  end

  defp generate_id do
    Base.encode16(:crypto.strong_rand_bytes(8), case: :lower)
  end

  defp validate_id!(id) when is_binary(id) do
    if Regex.match?(@id_format, id) do
      id
    else
      raise ArgumentError,
            "invalid toast id #{inspect(id)}; expected [A-Za-z0-9][A-Za-z0-9_-]{0,63}"
    end
  end

  defp validate_id!(id), do: raise(ArgumentError, "invalid toast id #{inspect(id)}")

  defp validate_opts!(opts) when is_list(opts), do: opts

  defp validate_opts!(opts),
    do: raise(ArgumentError, "toast options must be a keyword list, got: #{inspect(opts)}")

  @doc "The flash key for a toast id."
  def key(id) when is_binary(id), do: @prefix <> id

  defp dom_id(id), do: "flint-toast-" <> id
  defp toast_key?(key), do: is_binary(key) and String.starts_with?(key, @prefix)

  defp standard_key?(key, :all), do: is_binary(key) and not toast_key?(key)
  defp standard_key?(key, keys), do: to_string(key) in keys and not toast_key?(key)

  defp standard_order(key, :all), do: to_string(key)
  defp standard_order(key, keys), do: Enum.find_index(keys, &(&1 == to_string(key))) || 999

  defp normalize_flash_keys(:all), do: :all
  defp normalize_flash_keys(keys) when is_list(keys), do: Enum.map(keys, &to_string/1)
  defp normalize_flash_keys(_keys), do: ["info", "error"]

  defp normalize_durations(durations) when is_map(durations) do
    Map.new(durations, fn {key, value} -> {to_string(key), normalize_duration(value)} end)
    |> Map.reject(fn {_key, value} -> value == :error end)
  end

  defp normalize_durations(_durations), do: %{}

  defp intent_for_flash_key("error"), do: "danger"
  defp intent_for_flash_key("info"), do: "info"
  defp intent_for_flash_key("success"), do: "success"
  defp intent_for_flash_key("warning"), do: "warning"
  defp intent_for_flash_key(_key), do: "neutral"

  defp flash(%Phoenix.LiveView.Socket{assigns: %{flash: flash}}), do: flash
  defp flash(%Plug.Conn{assigns: %{flash: flash}}), do: flash
  defp flash(_socket_or_conn), do: %{}

  defp existing_payload(socket_or_conn, key) do
    with value when is_binary(value) <- Map.get(flash(socket_or_conn), key),
         {:ok, payload} <- decode_payload(value) do
      payload
    else
      _ -> nil
    end
  end

  defp put_entry(%Phoenix.LiveView.Socket{} = socket, key, payload) do
    Phoenix.LiveView.put_flash(socket, key, payload)
  end

  defp put_entry(%Plug.Conn{} = conn, key, payload) do
    Phoenix.Controller.put_flash(conn, key, payload)
  end

  defp clear_entry(%Phoenix.LiveView.Socket{} = socket, key) do
    Phoenix.LiveView.clear_flash(socket, key)
  end

  defp clear_entry(%Plug.Conn{} = conn, key) do
    flash = Map.delete(conn.assigns[:flash] || %{}, key)
    Plug.Conn.assign(conn, :flash, flash)
  end

  defp warn(message) do
    require Logger
    Logger.warning("[FlintUI.Toast] " <> message)
  end
end
