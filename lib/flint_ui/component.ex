defmodule FlintUI.Component do
  @moduledoc """
  FlintUI component behaviour module.

  A base component `use FlintUI.Component` and implements `meta/0`,
  `build_attrs/1`, and `render/1`. The anatomy metadata callbacks
  (`parts_attrs/0`, `states/0`) are generated from the `@flint_schema` module
  attribute, so the parts are declared once:

      @flint_schema [
        parts: [
          root: [
            %{name: "[data-element]", value: "button", doc: "Identifies the component type."},
            %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
            %{name: "[data-disabled]", value: "boolean", doc: "Present when `disabled` is set."}
          ]
        ],
        states: [
          {"disabled", attr: "[data-disabled]", doc: "The button is disabled."}
        ]
      ]

  `:parts` lists the parts in DOM order, root first, each with the attributes
  its element carries. Data attributes are written as selectors
  (`[data-disabled]`), plain attributes (`aria-busy`, `role`) without brackets;
  the docs read part hooks from the bracketed form. `:states` derives each
  selector from the root's `data-element` value and a declared attribute, so a
  state cannot drift from the parts declaration. Pass `:value` to match an
  attribute value (`[data-state="open"]`), `:part` to target a non-root part
  (derived as a descendant selector), and `:selector` to override the derived
  selector for shapes derivation cannot express (`:not()`, `:is()`, selector
  lists, cross-element selectors).

  The function's Phoenix attributes and slots are declared with
  `schema_attrs/2` immediately before the function's first `def` clause (Phoenix
  attaches pending declarations to the next function defined):

      @doc false

      schema_attrs :render,
        attrs: [
          %{name: :rest, type: :global, include: ~w(href navigate patch), doc: "Additional HTML attributes."}
        ],
        slots: [
          %{name: :inner_block, required: true, doc: "The content of the button."}
        ]

      @impl true
      def render(assigns) do
        ...
      end

  Option values pass through to Phoenix verbatim, a `:global` attribute
  auto-declares the `flint_parts` assign, and slot entries take an optional
  `:attrs` list for slot attributes. Secondary function components in the same
  module get their own `schema_attrs :name, ...` call. `__before_compile__`
  fails when a function registered declarations that no `schema_attrs` call
  declares (or vice versa), so a missing or misplaced call cannot go unnoticed.

  `build_attrs/1` stays hand-written: the schema declares what each part
  carries, the function decides when. `FlintUI.PartsContract` (test support)
  renders the component and fails when an emitted attribute is undeclared or a
  declared state selector matches nothing.
  """

  @doc """
  Returns the component's metadata struct with information about the component,
  such as its name, type, and the version it was introduced in.
  """
  @callback meta :: FlintUI.Meta.t()

  @doc """
  Returns a list of events that the component can emit, along with their metadata.
  """
  @callback events :: list(FlintUI.Meta.Event.t())

  @doc """
  Returns a map of the component's parts, where each key is a part name (atom) and the value
  is a map of attributes to be spread onto that part's root element. The minimum required
  parts is the `:root`, but additional parts can be defined as needed.

  The generated component wrapper calls this once per render and exposes the result to
  the template as the `@flint_parts` assign, so a part's attributes are spread with
  `{@flint_parts[:part_name]}`.

  Because components declare a `:global` attribute (usually `:rest`), Phoenix splits the
  assigns it receives into declared ones and caller globals. An undeclared `:flint_parts`
  would be swept into that global map and the part spread would raise, so every component
  must declare it immediately before `render/1`:

      attr :flint_parts, :map, default: nil, doc: false

  Compilation fails when a component declares a `:global` attribute without it.

  A caller attribute wins over the same attribute on the root part. That keeps a
  composed component (one FlintUI component used as a part of another) from
  rendering the attribute twice while it keeps its own `data-element`. A button
  used as a collapsible trigger keeps `data-element="button"` and takes the
  trigger's `data-part`:

      <.collapsible id="details">
        <:trigger :let={attrs}>
          <.button {attrs}>Toggle</.button>
        </:trigger>
        <:content>Content</:content>
      </.collapsible>
  """
  @callback build_attrs(assigns :: map()) :: map()

  @doc """
  Renders the component's HTML structure.
  """
  @callback render(assigns :: map()) :: Phoenix.LiveView.Rendered.t()

  @doc """
  Returns the component's parts as an ordered list of `{part, attrs}` tuples,
  where each part name (atom) maps to a list of `FlintUI.Meta.PartAttr` structs
  describing the HTML/data attributes applied to that part's DOM element.

  Generated from the `:parts` key of `@flint_schema` (see the moduledoc); a
  component that declares it must not define this callback itself. The list is
  in DOM order, root first, and the docs render the data-attribute and
  CSS-part tables in this order.
  """
  @callback parts_attrs :: [{atom(), [FlintUI.Meta.PartAttr.t()]}]

  @doc """
  Returns a list of `FlintUI.Meta.CSSVar` structs describing CSS custom properties
  emitted by the component, typically set by the JS hook for animation or layout
  calculations.
  """
  @callback css_vars :: [FlintUI.Meta.CSSVar.t()]

  @doc """
  Returns a list of `FlintUI.Meta.Keyboard` structs describing the keyboard
  interactions the component supports.
  """
  @callback keyboard :: [FlintUI.Meta.Keyboard.t()]

  @doc """
  Returns a list of `FlintUI.Meta.State` structs describing the state selectors
  the component exposes. States are `data-*` hooks, not `:state()` custom states.

  Generated from the `:states` key of `@flint_schema`; each selector derives
  from the root's `data-element` value and the declared attribute (with
  `:value` for value matching, `:part` for descendant part selectors) unless
  an explicit `:selector` is given.
  """
  @callback states :: [FlintUI.Meta.State.t()]

  @doc """
  Returns a list of `FlintUI.Meta.Command` structs describing the client commands
  the component accepts.
  """
  @callback commands :: [FlintUI.Meta.Command.t()]

  @optional_callbacks events: 0,
                      parts_attrs: 0,
                      css_vars: 0,
                      keyboard: 0,
                      states: 0,
                      commands: 0

  defmacro __using__(_opts) do
    quote do
      use Phoenix.Component
      alias Phoenix.LiveView.JS

      import FlintUI.API
      import FlintUI.Component, only: [schema_attrs: 1, schema_attrs: 2]

      alias FlintUI.Meta

      @behaviour FlintUI.Component

      Module.register_attribute(__MODULE__, :flint_schema, persist: false)
      Module.register_attribute(__MODULE__, :flint_schema_api, accumulate: true)

      @before_compile FlintUI.Component
    end
  end

  @doc """
  Emits the `attr`/`slot` declarations for a component function from the
  declaration passed as the argument.

  Place the call immediately before the function's first `def` clause (after
  any `@doc`): Phoenix attaches pending declarations to the next function
  defined. The first argument is the function name (`:render` when the
  declaration is given alone); the declaration takes `:attrs` and `:slots`
  keys whose entries are maps:

      @doc false

      schema_attrs :render,
        attrs: [
          %{name: :rest, type: :global, include: ~w(href navigate patch), doc: "Additional HTML attributes."}
        ],
        slots: [
          %{name: :inner_block, required: true, doc: "The content of the button."}
        ]

      @impl true
      def render(assigns) do
        ...
      end

  Attribute and slot option values pass through to Phoenix verbatim. A
  `:global` attribute auto-declares the `flint_parts` assign first. Slot
  entries take an optional `:attrs` list for slot attributes (emitted as the
  slot do-block form). `__before_compile__` fails when a function registered
  declarations that no `schema_attrs` call declares (or vice versa), so a
  missing or misplaced call cannot go unnoticed.
  """
  defmacro schema_attrs(first, second \\ nil) do
    caller = __CALLER__

    {name, decl} =
      cond do
        is_nil(second) and is_list(first) ->
          {:render, first}

        is_atom(first) and is_list(second) ->
          {first, second}

        true ->
          schema_raise(
            caller,
            "expected schema_attrs(attrs: ..., slots: ...) or schema_attrs(:name, attrs: ..., slots: ...)"
          )
      end

    unless Keyword.keyword?(decl) do
      schema_raise(
        caller,
        "the declaration must be a keyword list with :attrs and/or :slots keys"
      )
    end

    case Keyword.keys(decl) -- [:attrs, :slots] do
      [] ->
        :ok

      unknown ->
        schema_raise(
          caller,
          "unknown declaration keys #{inspect(unknown)} (allowed: :attrs, :slots)"
        )
    end

    attrs = decl[:attrs] || []
    slots = decl[:slots] || []

    unless is_list(attrs) and is_list(slots) do
      schema_raise(caller, ":attrs and :slots must be lists")
    end

    attr_parts = Enum.map(attrs, &attr_parts!(&1, caller))
    slot_parts = Enum.map(slots, &slot_parts!(&1, caller))

    {attr_calls, attr_names} =
      if Enum.any?(attr_parts, fn {_name, type, _opts} -> type == :global end) and
           not Enum.any?(attr_parts, fn {name, _type, _opts} -> name == :flint_parts end) do
        names = [:flint_parts | Enum.map(attr_parts, &elem(&1, 0))]
        {[flint_parts_call() | Enum.map(attr_parts, &attr_call/1)], names}
      else
        {Enum.map(attr_parts, &attr_call/1), Enum.map(attr_parts, &elem(&1, 0))}
      end

    slot_calls = Enum.map(slot_parts, &slot_call/1)
    slot_names = Enum.map(slot_parts, &elem(&1, 0))

    quote do
      @flint_schema_api {unquote(name), %{attrs: unquote(attr_names), slots: unquote(slot_names)}}

      unquote_splicing(attr_calls ++ slot_calls)
    end
  end

  @attr_keys [:name, :type, :default, :values, :required, :include, :examples, :doc]
  @slot_keys [:name, :required, :doc, :validate_attrs, :attrs]

  # Returns {name_ast, type_ast, opts_ast} from an attr map AST, passing
  # option values through to Phoenix verbatim.
  defp attr_parts!(attr_ast, caller) do
    pairs = map_pairs!(attr_ast, caller, "attr")

    case Keyword.keys(pairs) -- @attr_keys do
      [] ->
        :ok

      unknown ->
        schema_raise(
          caller,
          "unknown attr keys #{inspect(unknown)} (allowed: #{inspect(@attr_keys)})"
        )
    end

    name = pairs[:name]
    type = pairs[:type]

    unless is_atom(name) do
      schema_raise(caller, "attr :name must be a literal atom")
    end

    if is_nil(type) do
      schema_raise(caller, "attr #{inspect(name)} needs a :type")
    end

    opts = for {k, v} <- pairs, k not in [:name, :type], do: {k, v}

    {name, type, opts}
  end

  # Returns {name_ast, opts_ast, nested_attr_parts} from a slot map AST.
  defp slot_parts!(slot_ast, caller) do
    pairs = map_pairs!(slot_ast, caller, "slot")

    case Keyword.keys(pairs) -- @slot_keys do
      [] ->
        :ok

      unknown ->
        schema_raise(
          caller,
          "unknown slot keys #{inspect(unknown)} (allowed: #{inspect(@slot_keys)})"
        )
    end

    name = pairs[:name]

    unless is_atom(name) do
      schema_raise(caller, "slot :name must be a literal atom")
    end

    nested = pairs[:attrs] || []

    unless is_list(nested) do
      schema_raise(caller, "slot #{inspect(name)} :attrs must be a list")
    end

    opts = for {k, v} <- pairs, k not in [:name, :attrs], do: {k, v}
    nested_parts = Enum.map(nested, &attr_parts!(&1, caller))

    {name, opts, nested_parts}
  end

  defp map_pairs!(ast, caller, kind) do
    case ast do
      {:%{}, _meta, pairs} ->
        unless Enum.all?(pairs, fn {k, _v} -> is_atom(k) end) do
          schema_raise(caller, "#{kind} map keys must be atoms")
        end

        pairs

      _ ->
        schema_raise(caller, "#{kind} entries must be maps, got: #{Macro.to_string(ast)}")
    end
  end

  defp attr_call({name, type, opts}) do
    quote do
      Phoenix.Component.attr(unquote(name), unquote(type), unquote(opts))
    end
  end

  defp slot_call({name, opts, []}) do
    quote do
      Phoenix.Component.slot(unquote(name), unquote(opts))
    end
  end

  defp slot_call({name, opts, nested_parts}) do
    nested_calls = Enum.map(nested_parts, &attr_call/1)

    quote do
      Phoenix.Component.slot unquote(name), unquote(opts) do
        (unquote_splicing(nested_calls))
      end
    end
  end

  defp flint_parts_call do
    quote do
      Phoenix.Component.attr(:flint_parts, :map, default: nil, doc: false)
    end
  end

  defp schema_raise(caller, message) do
    raise CompileError,
      file: caller.file,
      line: caller.line,
      description: "schema_attrs: #{message}"
  end

  @doc false
  defmacro __before_compile__(env) do
    components = Module.get_attribute(env.module, :__components__) || %{}

    case components[:render] do
      %{attrs: attrs, line: line} ->
        names = Enum.map(attrs, & &1.name)

        if Enum.any?(attrs, &(&1.type == :global)) and :flint_parts not in names do
          raise CompileError,
            file: env.file,
            line: line,
            description: """
            #{inspect(env.module)} declares a :global attribute but not `:flint_parts`.

            Phoenix splits the assigns a component receives, keeping only the attributes,
            slots and reserved assigns it declares and sweeping everything else into the
            global attribute. `FlintUI.API` sets the `:flint_parts` assign before calling
            `render/1`, so without the declaration it lands in the global map and the
            part spread in the template raises.

            Declare it immediately before `render/1`:

                attr :flint_parts, :map, default: nil, doc: false
            """
        end

      _ ->
        :ok
    end

    schema = env.module |> Module.get_attribute(:flint_schema) |> validate_schema!(env)

    check_schema_api!(env)

    generated = parts_attrs_ast(schema, env) ++ states_ast(schema, env)

    quote do
      (unquote_splicing(generated))
    end
  end

  # @flint_schema validation and callback generation, run at compile time.

  # Fails when a component function registered attr/slot declarations that no
  # schema_attrs call declares (or vice versa) — a missing or misplaced call.
  defp check_schema_api!(env) do
    records = Module.get_attribute(env.module, :flint_schema_api) || []
    comps = Module.get_attribute(env.module, :__components__) || %{}

    for {name, %{attrs: attr_names, slots: slot_names}} <- records do
      stored = comps[name]

      if is_nil(stored) do
        schema_error!(
          env,
          "schema_attrs(#{inspect(name)}) declares an API but no component function registered it — place the call immediately before the function's first def clause"
        )
      end

      stored_attrs = MapSet.new(stored[:attrs] || [], & &1.name)
      stored_slots = MapSet.new(stored[:slots] || [], & &1.name)

      unless MapSet.new(attr_names) == stored_attrs do
        schema_error!(
          env,
          "API mismatch for #{inspect(name)}: schema_attrs declares attrs #{inspect(attr_names)} but the function registered #{inspect(Enum.sort(MapSet.to_list(stored_attrs)))}"
        )
      end

      unless MapSet.new(slot_names) == stored_slots do
        schema_error!(
          env,
          "API mismatch for #{inspect(name)}: schema_attrs declares slots #{inspect(slot_names)} but the function registered #{inspect(Enum.sort(MapSet.to_list(stored_slots)))}"
        )
      end
    end

    # Reverse direction, only for modules that use schema_attrs at all (modules
    # still on hand-written declarations are left alone).
    if records != [] do
      for {name, c} <- comps, (c[:attrs] || []) != [] or (c[:slots] || []) != [] do
        unless Enum.any?(records, fn {recorded, _api} -> recorded == name end) do
          schema_error!(
            env,
            "component #{inspect(name)} registered attr/slot declarations but no schema_attrs call declares them — replace the hand-written attr/slot block with a schema_attrs call"
          )
        end
      end
    end

    :ok
  end

  @schema_keys [:parts, :states]

  defp validate_schema!(nil, _env), do: %{parts: nil, states: nil}

  defp validate_schema!(schema, env) do
    unless Keyword.keyword?(schema) do
      schema_error!(
        env,
        "expected a keyword list with :parts and/or :states, got: #{inspect(schema)}"
      )
    end

    case Keyword.keys(schema) -- @schema_keys do
      [] ->
        :ok

      unknown ->
        schema_error!(env, "unknown keys #{inspect(unknown)} (expected :parts and/or :states)")
    end

    parts = schema[:parts] && validate_parts!(schema[:parts], env)

    if schema[:states] && is_nil(parts) do
      schema_error!(env, ":states derives its selectors from :parts, but no :parts are declared")
    end

    states = schema[:states] && validate_states!(schema[:states], parts, env)

    %{parts: parts, states: states}
  end

  defp validate_parts!(parts, env) do
    unless Keyword.keyword?(parts) and parts != [] do
      schema_error!(
        env,
        ":parts expects a non-empty keyword list of parts in DOM order, got: #{inspect(parts)}"
      )
    end

    keys = Keyword.keys(parts)

    unless hd(keys) == :root do
      schema_error!(env, ":parts must be declared in DOM order with :root first")
    end

    if length(keys) != length(Enum.uniq(keys)) do
      schema_error!(env, ":parts declares a part twice: #{inspect(keys)}")
    end

    Enum.each(parts, fn {part, attrs} ->
      unless is_list(attrs) and attrs != [] do
        schema_error!(env, "part #{inspect(part)} expects a non-empty list of attribute maps")
      end

      names = Enum.map(attrs, &validate_part_attr!(&1, part, env))

      if length(names) != length(Enum.uniq(names)) do
        schema_error!(env, "part #{inspect(part)} declares an attribute twice: #{inspect(names)}")
      end
    end)

    root_data_element!(parts, env)

    parts
  end

  defp validate_part_attr!(attr, part, env) do
    unless is_map(attr) and Map.keys(attr) -- [:name, :value, :doc] == [] do
      schema_error!(
        env,
        "part #{inspect(part)} attribute expects a map with :name, :value, and :doc keys, got: #{inspect(attr)}"
      )
    end

    name = attr[:name]

    unless is_binary(name) do
      schema_error!(
        env,
        "part #{inspect(part)} attribute needs a :name string, got: #{inspect(name)}"
      )
    end

    unless is_binary(attr[:doc]) do
      schema_error!(
        env,
        "part #{inspect(part)} attribute #{inspect(name)} needs a :doc string (the docs render it)"
      )
    end

    unless is_nil(attr[:value]) or is_binary(attr[:value]) do
      schema_error!(
        env,
        "part #{inspect(part)} attribute #{inspect(name)} :value must be a string or nil"
      )
    end

    if String.starts_with?(name, "data-") do
      schema_error!(
        env,
        "data attribute #{inspect(name)} must be written as a selector (\"[#{name}]\"); the docs read part hooks from the bracketed form"
      )
    end

    name
  end

  defp validate_states!(states, parts, env) do
    unless is_list(states) do
      schema_error!(env, ":states expects a list of {name, opts} tuples, got: #{inspect(states)}")
    end

    Enum.map(states, fn
      {name, opts} when is_binary(name) and is_list(opts) ->
        unless Keyword.keyword?(opts) do
          schema_error!(env, "state #{inspect(name)} options must be a keyword list")
        end

        case Keyword.keys(opts) -- [:attr, :value, :doc, :part, :selector] do
          [] ->
            :ok

          unknown ->
            schema_error!(env, "state #{inspect(name)} has unknown options #{inspect(unknown)}")
        end

        unless is_binary(opts[:doc]) do
          schema_error!(env, "state #{inspect(name)} needs a :doc string (the docs render it)")
        end

        part = opts[:part] || :root

        unless is_atom(part) do
          schema_error!(env, "state #{inspect(name)} :part must be an atom")
        end

        attr = opts[:attr]
        value = opts[:value]
        selector = opts[:selector]

        cond do
          is_nil(attr) and is_nil(selector) ->
            schema_error!(
              env,
              "state #{inspect(name)} needs :attr (to derive the selector) or an explicit :selector"
            )

          not is_nil(attr) and not is_binary(attr) ->
            schema_error!(env, "state #{inspect(name)} :attr must be a string")

          not is_nil(attr) and String.contains?(attr, "=") ->
            schema_error!(
              env,
              "state #{inspect(name)} :attr must be a plain attribute name; pass :value separately"
            )

          not is_nil(value) and not is_binary(value) ->
            schema_error!(env, "state #{inspect(name)} :value must be a string")

          not is_nil(value) and is_nil(attr) ->
            schema_error!(env, "state #{inspect(name)} :value requires :attr")

          not is_nil(selector) and not is_binary(selector) ->
            schema_error!(env, "state #{inspect(name)} :selector must be a string")

          true ->
            :ok
        end

        if attr && is_nil(selector) do
          case Keyword.get(parts, part) do
            nil ->
              schema_error!(
                env,
                "state #{inspect(name)} targets part #{inspect(part)}, which :parts does not declare"
              )

            part_attrs ->
              declared = MapSet.new(part_attrs, &attr_key(&1.name))

              unless MapSet.member?(declared, attr_key(attr)) do
                schema_error!(
                  env,
                  "state #{inspect(name)} references #{inspect(attr)}, which part #{inspect(part)} does not declare"
                )
              end
          end
        end

        {name, Keyword.put(opts, :part, part)}

      other ->
        schema_error!(env, ":states expects {name, opts} tuples, got: #{inspect(other)}")
    end)
  end

  defp parts_attrs_ast(%{parts: nil}, _env), do: []

  defp parts_attrs_ast(%{parts: parts}, env) do
    if Module.defines?(env.module, {:parts_attrs, 0}) do
      schema_error!(
        env,
        "declares @flint_schema :parts, which generates parts_attrs/0, but also defines parts_attrs/0 itself — remove the hand-written function"
      )
    end

    data =
      Enum.map(parts, fn {part, attrs} ->
        {part,
         Enum.map(attrs, fn attr ->
           %FlintUI.Meta.PartAttr{
             name: attr.name,
             value: Map.get(attr, :value),
             description: attr.doc
           }
         end)}
      end)

    [
      quote(do: @impl(true)),
      quote do
        def parts_attrs do
          unquote(Macro.escape(data))
        end
      end
    ]
  end

  defp states_ast(%{states: nil}, _env), do: []

  defp states_ast(%{states: states, parts: parts}, env) do
    if Module.defines?(env.module, {:states, 0}) do
      schema_error!(
        env,
        "declares @flint_schema :states, which generates states/0, but also defines states/0 itself — remove the hand-written function"
      )
    end

    data =
      Enum.map(states, fn {name, opts} ->
        %FlintUI.Meta.State{
          name: name,
          description: opts[:doc],
          selector: opts[:selector] || derive_selector(parts, opts)
        }
      end)

    [
      quote(do: @impl(true)),
      quote do
        def states do
          unquote(Macro.escape(data))
        end
      end
    ]
  end

  @doc false
  def derive_selector(parts, opts) do
    root_element =
      root_data_element(parts) ||
        raise ArgumentError, "parts do not declare [data-element] with a value on :root"

    segment = attr_segment(opts[:attr], opts[:value])

    case opts[:part] || :root do
      :root ->
        ~s([data-element="#{root_element}"]) <> segment
        ~s([data-element="#{root_element}"]) <> segment

      part ->
        ~s([data-element="#{root_element}"] [data-part="#{part_hook(parts, part)}"]) <> segment
    end
  end

  defp attr_segment(attr, value) do
    inner = attr_key(attr)
    if value, do: ~s([#{inner}="#{value}"]), else: "[#{inner}]"
  end

  defp root_data_element(parts) do
    with {:root, attrs} <- List.keyfind(parts, :root, 0),
         %{value: value} when is_binary(value) <- Enum.find(attrs, &(&1.name == "[data-element]")) do
      value
    else
      _ -> nil
    end
  end

  # The data-part hook of a part is its "[data-part]" attribute value, which
  # is not always the part key (:'select_all' renders data-part="select-all").
  defp part_hook(parts, part) do
    case List.keyfind(parts, part, 0) do
      {_, attrs} ->
        case Enum.find(attrs, &(&1.name == "[data-part]")) do
          %{value: value} when is_binary(value) and value != "" -> value
          _ -> to_string(part)
        end

      nil ->
        to_string(part)
    end
  end

  defp root_data_element!(parts, env) do
    root_data_element(parts) ||
      schema_error!(
        env,
        "the :root part must declare [data-element] with a static value (data-element lives on the root only)"
      )
  end

  @doc false
  def attr_key(name) do
    name
    |> String.replace(~r/="[^"]*"/, "")
    |> String.trim_leading("[")
    |> String.trim_trailing("]")
  end

  defp schema_error!(env, message) do
    raise CompileError,
      file: env.file,
      line: env.line,
      description: "invalid @flint_schema in #{inspect(env.module)}: #{message}"
  end
end
