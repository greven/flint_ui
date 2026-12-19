defmodule FlintUI.Command do
  @moduledoc """
  Client command dispatch for FlintUI components.

  Commands let Elixir code drive a component's local UI state both from a
  `Phoenix.LiveView.JS` chain and from a LiveView handler (`push_event/4`).
  Both transports use the same `fl:command` envelope and are handled by the
  component's JavaScript hook.
  """

  alias Phoenix.LiveView.JS
  alias Phoenix.LiveView.Socket

  @dispatch_opts [:notify, :force, :on_result, :ref, :to, :dispatch]

  @doc """
  Dispatches a command to the component instance with the given DOM id.

  Accepts a `%Phoenix.LiveView.JS{}` (client transport) or a
  `%Phoenix.LiveView.Socket{}` (server transport). Options:

    * `:notify` - whether the command emits user-like server callbacks. Defaults
      to `true` for JS commands and `false` for server commands.
    * `:force` - bypasses cancelable component guards (for example
      `fl:collapsible:before-close`). Defaults to `false`.
    * `:on_result` - server event name that receives the command result.
    * `:ref` - opaque token echoed in the result event.
    * `:to` - JS only. Selector to dispatch to instead of the id selector `#<id>`.
    * `:dispatch` - socket only. Passed through to `push_event/4` (for example
      `dispatch: :before`).
  """
  def dispatch(target, component, id, command, payload \\ %{}, opts \\ [])

  def dispatch(%JS{} = js, component, id, command, payload, opts) do
    validate_opts!(opts)
    envelope = envelope("client", component, id, command, payload, opts)
    selector = opts[:to] || id_selector!(id)
    JS.dispatch(js, "fl:command", to: selector, detail: envelope)
  end

  def dispatch(%Socket{} = socket, component, id, command, payload, opts) do
    validate_opts!(opts)

    unless is_binary(id) and id != "" do
      raise ArgumentError,
            "server commands require a non-empty component id, got: #{inspect(id)}"
    end

    envelope = envelope("server", component, id, command, payload, opts)
    push_opts = if dispatch = opts[:dispatch], do: [dispatch: dispatch], else: []
    Phoenix.LiveView.push_event(socket, "fl:command", envelope, push_opts)
  end

  def dispatch(target, _component, _id, _command, _payload, _opts) do
    raise ArgumentError,
          "expected a Phoenix.LiveView.JS or Phoenix.LiveView.Socket, got: #{inspect(target)}"
  end

  defp envelope(source, component, id, command, payload, opts) do
    %{
      "component" => slug(component, :component),
      "id" => id,
      "command" => slug(command, :command),
      "payload" => normalize_payload(payload),
      "source" => source,
      "notify" => Keyword.get(opts, :notify, source == "client"),
      "force" => Keyword.get(opts, :force, false),
      "result_event" => Keyword.get(opts, :on_result),
      "ref" => Keyword.get(opts, :ref)
    }
  end

  defp id_selector!(id) when is_binary(id) and id != "", do: "##{id}"

  defp id_selector!(id) do
    raise ArgumentError,
          "JS commands require a component id or a :to selector, got: #{inspect(id)}"
  end

  defp slug(value, label) when is_atom(value), do: slug(Atom.to_string(value), label)

  defp slug(value, _label) when is_binary(value) and value != "", do: value

  defp slug(value, label) do
    raise ArgumentError, "invalid command #{label} #{inspect(value)}"
  end

  defp normalize_payload(payload) when is_list(payload) do
    if Keyword.keyword?(payload) do
      payload |> Map.new() |> normalize_payload()
    else
      raise ArgumentError,
            "expected command payload to be a map or keyword list, got: #{inspect(payload)}"
    end
  end

  defp normalize_payload(payload) when is_map(payload) do
    Map.new(payload, fn
      {key, value} when is_atom(key) -> {Atom.to_string(key), value}
      {key, value} when is_binary(key) -> {key, value}
      {key, _value} -> raise ArgumentError, "invalid command payload key: #{inspect(key)}"
    end)
  end

  defp normalize_payload(payload) do
    raise ArgumentError,
          "expected command payload to be a map or keyword list, got: #{inspect(payload)}"
  end

  defp validate_opts!(opts) do
    unless Keyword.keyword?(opts) do
      raise ArgumentError, "expected command options to be a keyword list"
    end

    case Keyword.keys(opts) -- @dispatch_opts do
      [] -> :ok
      unknown -> raise ArgumentError, "unknown command options: #{inspect(unknown)}"
    end

    if on_result = opts[:on_result] do
      unless is_binary(on_result) and on_result != "" do
        raise ArgumentError,
              "expected :on_result to be a non-empty event name, got: #{inspect(on_result)}"
      end
    end

    for key <- [:notify, :force], Keyword.has_key?(opts, key) do
      unless is_boolean(opts[key]) do
        raise ArgumentError, "expected #{inspect(key)} to be a boolean"
      end
    end

    :ok
  end
end
