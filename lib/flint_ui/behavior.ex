defmodule FlintUI.Behavior do
  @moduledoc """
  A component's client/server behavior contract, declared once.

  A base component with JavaScript behavior declares the contract with
  `use FlintUI.Behavior` (placed after `use FlintUI.Component`) instead of
  hand-writing the metadata callbacks, the typed command helpers, and the
  hook name independently on the Elixir and TypeScript sides:

      use FlintUI.Behavior,
        hook: "FlintUI.Modal",
        commands: [
          open: [doc: "Opens the modal.", result: "`open` boolean state."],
          close: [doc: "Closes the modal.", result: "`open` boolean state."],
          toggle: [doc: "Toggles the modal.", result: "`open` boolean state."]
        ],
        events: [
          change: [
            source: :client,
            doc: "Dispatched on the dialog whenever the open state changes."
          ]
        ],
        server_callbacks: [
          on_open: [payload: [:id, :open]],
          on_close: [payload: [:id, :open]],
          on_toggle: [payload: [:id, :open]]
        ]

  From this one declaration the component module gets:

    * `commands/0` and `events/0` — the `FlintUI.Component` metadata callbacks
      the docs read,
    * a typed helper per command (`open_modal/2` etc.) dispatching through
      `FlintUI.Command`, unless the command sets `generate: false` — complex
      helpers (payload building, validation, custom targets) stay hand-written
      and declare their function name with `helper:`,
    * `server_callback_attrs/1` — the `data-on-*` map `build_attrs/1` merges
      into the root part,
    * `hook_name/0` and `behavior/0` — the hook name and the schema itself.

  Keyboard interactions stay a hand-written `keyboard/0` callback: they are
  docs prose, not a cross-side contract. `FlintUI.Base` reads the schema to
  export the helpers, so the aux lists in `FlintUI.Base` no longer hand-list
  them, and `mix flint.gen.contracts` renders every schema into
  `assets/src/contracts.gen.ts`, which the JS hooks import. A test pins the
  generated file to the schemas, so the two sides cannot drift apart silently.
  `__before_compile__` fails when a declared helper name matches no function
  in the module.

  ## Options

    * `:hook` — the JS hook name (`"FlintUI.Modal"`); required when commands
      are declared.
    * `:component` — the command envelope slug; defaults to the underscored
      module name (`:modal` for `FlintUI.Base.Modal`).
    * `:commands` — keyword list of command name to options:
      `:doc` (required), `:payload`, `:result`, `:helper` (function name,
      defaults to `"<command>_<component>"`), `:helper_doc` (the function
      `@doc`, defaults to `:doc`), and `:generate` (`false` keeps the helper
      hand-written).
    * `:events` — keyword list of event key to options: `:name` (defaults to
      `"fl:<component>:<key>"`), `:source` (`:client` or `:server`), `:doc`
      (required), `:required`.
    * `:server_callbacks` — keyword list of attribute name (`:on_open`) to
      options (`:payload`); each renders as a `data-on-open` attribute whose
      dataset key is `onOpen`. The TypeScript contract maps each attribute
      name to its dataset key, so renaming an attribute on the Elixir side is
      a compile error on the TS side.
  """

  @options [:hook, :component, :commands, :events, :server_callbacks]
  @command_options [:doc, :payload, :result, :helper, :helper_doc, :generate]
  @event_options [:name, :source, :doc, :required]
  @callback_options [:payload]

  defmacro __using__(opts) do
    schema = normalize!(opts, __CALLER__.module)

    injected =
      []
      |> maybe_hook_name(schema)
      |> maybe_metadata(schema)
      |> Kernel.++(helper_defs(schema))
      |> maybe_server_callback_attrs(schema)

    quote do
      Module.register_attribute(__MODULE__, :flint_behavior, persist: true)
      @before_compile FlintUI.Behavior

      @flint_behavior unquote(Macro.escape(schema))

      @doc false
      def behavior, do: @flint_behavior

      unquote_splicing(injected)
    end
  end

  defmacro __before_compile__(env) do
    case Module.get_attribute(env.module, :flint_behavior) do
      nil ->
        :ok

      schema ->
        definitions = Module.definitions_in(env.module)

        for command <- schema.commands do
          unless Enum.any?(definitions, fn {name, _arity} -> name == command.helper end) do
            raise CompileError,
              file: env.file,
              line: env.line,
              description:
                "FlintUI.Behavior: command #{inspect(command.name)} of #{inspect(env.module)} " <>
                  "declares the helper `#{command.helper}`, but the module defines no such " <>
                  "function. Define it by hand, point `helper:` at its name, or drop " <>
                  "`generate: false`."
          end
        end
    end

    quote do
    end
  end

  @doc """
  Returns the behavior schema of a component module, or `nil` when the module
  declares none.
  """
  def schema(module) when is_atom(module) do
    Code.ensure_compiled!(module)
    if function_exported?(module, :behavior, 0), do: module.behavior()
  end

  @doc """
  Returns the public helper function names a component module declares for its
  commands, in declaration order.
  """
  def command_helpers(module) when is_atom(module) do
    case schema(module) do
      nil -> []
      schema -> Enum.map(schema.commands, & &1.helper)
    end
  end

  @doc false
  def command_helpers_for(name) when is_atom(name) do
    name |> FlintUI.API.component_module() |> command_helpers()
  end

  @doc """
  Renders the TypeScript contracts file (`assets/src/contracts.gen.ts`) from
  every registered component's behavior schema.
  """
  def contracts_ts do
    entries =
      for name <- FlintUI.Base.components() do
        module = FlintUI.API.component_module(name)

        case schema(module) do
          nil -> nil
          schema -> {name, schema}
        end
      end
      |> Enum.reject(&is_nil/1)
      |> Enum.sort_by(fn {name, _schema} -> Atom.to_string(name) end)

    body =
      case render_entries(entries) do
        "" ->
          "export const contracts = {} as const satisfies Record<string, ComponentContract>;\n"

        rendered ->
          "export const contracts = {\n" <>
            rendered <> "} as const satisfies Record<string, ComponentContract>;\n"
      end

    header() <> body
  end

  ## Normalization

  defp normalize!(opts, module) do
    unless Keyword.keyword?(opts) do
      raise ArgumentError,
            "expected `use FlintUI.Behavior` options to be a keyword list, got: #{inspect(opts)}"
    end

    case Keyword.keys(opts) -- @options do
      [] ->
        :ok

      unknown ->
        raise ArgumentError, "unknown `use FlintUI.Behavior` options: #{inspect(unknown)}"
    end

    component = Keyword.get(opts, :component) || default_component(module)
    hook = Keyword.get(opts, :hook)
    commands = normalize_commands(Keyword.get(opts, :commands, []), component)
    events = normalize_events(Keyword.get(opts, :events, []), component)
    callbacks = normalize_callbacks(Keyword.get(opts, :server_callbacks, []))

    if commands != [] and is_nil(hook) do
      raise ArgumentError,
            "FlintUI.Behavior: a component with commands must declare `hook:`"
    end

    %{
      component: component,
      hook: hook,
      commands: commands,
      events: events,
      server_callbacks: callbacks
    }
  end

  defp default_component(module) do
    module |> Module.split() |> List.last() |> Macro.underscore() |> String.to_atom()
  end

  defp normalize_commands(commands, component) do
    commands
    |> Enum.map(fn
      {name, copts} when is_atom(name) and is_list(copts) ->
        validate_keys!(copts, @command_options, "command #{inspect(name)}")

        doc = required_string!(copts, :doc, "command #{inspect(name)}")

        %{
          name: name,
          doc: doc,
          payload: copts[:payload],
          result: copts[:result],
          helper: Keyword.get(copts, :helper, :"#{name}_#{component}"),
          helper_doc: copts[:helper_doc],
          generate: Keyword.get(copts, :generate, true)
        }

      other ->
        raise ArgumentError,
              "FlintUI.Behavior: expected commands as a keyword list of name to options, got: #{inspect(other)}"
    end)
    |> tap(fn commands ->
      commands
      |> Enum.map(& &1.helper)
      |> Enum.frequencies()
      |> Enum.each(fn
        {_helper, 1} ->
          :ok

        {helper, count} ->
          raise ArgumentError,
                "FlintUI.Behavior: #{count} commands share the helper name `#{helper}`"
      end)
    end)
  end

  defp normalize_events(events, component) do
    Enum.map(events, fn
      {key, eopts} when is_atom(key) and is_list(eopts) ->
        validate_keys!(eopts, @event_options, "event #{inspect(key)}")

        source = Keyword.get(eopts, :source, :client)

        unless source in [:client, :server] do
          raise ArgumentError,
                "FlintUI.Behavior: event #{inspect(key)} has invalid :source #{inspect(source)}"
        end

        %{
          key: key,
          name: Keyword.get(eopts, :name, "fl:#{component}:#{key}"),
          source: source,
          doc: required_string!(eopts, :doc, "event #{inspect(key)}"),
          required: Keyword.get(eopts, :required, false)
        }

      other ->
        raise ArgumentError,
              "FlintUI.Behavior: expected events as a keyword list of key to options, got: #{inspect(other)}"
    end)
  end

  defp normalize_callbacks(callbacks) do
    Enum.map(callbacks, fn
      {attr, copts} when is_atom(attr) and is_list(copts) ->
        validate_keys!(copts, @callback_options, "server callback #{inspect(attr)}")
        %{attr: attr, payload: Keyword.get(copts, :payload, [])}

      other ->
        raise ArgumentError,
              "FlintUI.Behavior: expected server_callbacks as a keyword list, got: #{inspect(other)}"
    end)
  end

  defp validate_keys!(opts, allowed, label) do
    case Keyword.keys(opts) -- allowed do
      [] ->
        :ok

      unknown ->
        raise ArgumentError, "FlintUI.Behavior: unknown #{label} options: #{inspect(unknown)}"
    end
  end

  defp required_string!(opts, key, label) do
    case opts[key] do
      value when is_binary(value) and value != "" ->
        value

      _ ->
        raise ArgumentError, "FlintUI.Behavior: #{label} requires a non-empty `#{key}` string"
    end
  end

  ## Generated definitions

  defp maybe_hook_name(acc, %{hook: nil}), do: acc

  defp maybe_hook_name(acc, _schema) do
    [
      quote do
        @doc "The JS hook name this component attaches, from the behavior schema."
        def hook_name, do: @flint_behavior[:hook]
      end
      | acc
    ]
  end

  defp maybe_metadata(acc, schema) do
    acc
    |> maybe_commands_metadata(schema)
    |> maybe_events_metadata(schema)
  end

  defp maybe_commands_metadata(acc, %{commands: []}), do: acc

  defp maybe_commands_metadata(acc, _schema) do
    [
      quote do
        @impl true
        def commands do
          Enum.map(@flint_behavior[:commands], fn command ->
            %FlintUI.Meta.Command{
              name: Atom.to_string(command[:name]),
              doc: command[:doc],
              payload: command[:payload],
              result: command[:result]
            }
          end)
        end
      end
      | acc
    ]
  end

  defp maybe_events_metadata(acc, %{events: []}), do: acc

  defp maybe_events_metadata(acc, _schema) do
    [
      quote do
        @impl true
        def events do
          Enum.map(@flint_behavior[:events], fn event ->
            %FlintUI.Meta.Event{
              name: event[:name],
              source: event[:source],
              doc: event[:doc],
              required: event[:required]
            }
          end)
        end
      end
      | acc
    ]
  end

  defp helper_defs(schema) do
    for command <- schema.commands, command.generate do
      doc = command.helper_doc || command.doc

      quote do
        @doc unquote(doc)
        def unquote(command.helper)(target \\ %Phoenix.LiveView.JS{}, id) do
          FlintUI.Command.dispatch(
            target,
            unquote(schema.component),
            id,
            unquote(command.name)
          )
        end
      end
    end
  end

  defp maybe_server_callback_attrs(acc, %{server_callbacks: []}), do: acc

  defp maybe_server_callback_attrs(acc, schema) do
    pairs =
      Enum.map(schema.server_callbacks, fn callback ->
        {data_attr(callback.attr), callback.attr}
      end)

    [
      quote do
        @doc false
        def server_callback_attrs(assigns) do
          unquote(Macro.escape(pairs))
          |> Map.new(fn {data_attribute, attr} -> {data_attribute, Map.get(assigns, attr)} end)
        end
      end
      | acc
    ]
  end

  ## TypeScript rendering

  defp header do
    """
    // Generated by `mix flint.gen.contracts` from the `use FlintUI.Behavior` declarations.
    // Do not edit by hand: change the Elixir schema and regenerate.

    export interface ComponentContract {
      component: string;
      hook: string;
      commands: readonly string[];
      events: Readonly<Record<string, string>>;
      callbacks: Readonly<Record<string, string>>;
    }

    """
  end

  defp render_entries([]), do: ""

  defp render_entries(entries) do
    Enum.map_join(entries, fn {name, schema} ->
      commands =
        Enum.map_join(schema.commands, ", ", fn command ->
          inspect(Atom.to_string(command.name))
        end)

      events =
        case schema.events do
          [] ->
            "{}"

          events ->
            rendered =
              Enum.map_join(events, ", ", fn event ->
                "#{event.key}: #{inspect(event.name)}"
              end)

            "{ #{rendered} }"
        end

      callbacks =
        case schema.server_callbacks do
          [] ->
            "{}"

          callbacks ->
            rendered =
              Enum.map_join(callbacks, ", ", fn callback ->
                "#{callback.attr}: #{inspect(dataset_key(callback.attr))}"
              end)

            "{ #{rendered} }"
        end

      """
        #{name}: {
          component: #{inspect(Atom.to_string(schema.component))},
          hook: #{inspect(schema.hook)},
          commands: [#{commands}],
          events: #{events},
          callbacks: #{callbacks},
        },
      """
    end)
  end

  defp dataset_key(attr) do
    [first | rest] = attr |> Atom.to_string() |> String.split("_")
    Enum.join([first | Enum.map(rest, &String.capitalize/1)])
  end

  defp data_attr(attr) do
    "data-" <> String.replace(Atom.to_string(attr), "_", "-")
  end
end
