defmodule FlintUI.Docs.Component do
  @moduledoc """
  Builds and validates the normalized document for a styled component.

  Prose comes from the base module, behavior from its metadata callbacks, and
  the styled delta from the registry and compiled Phoenix component metadata.
  """

  alias FlintUI.Registry.Entry
  alias FlintUI.Registry.Prop

  @doc """
  Fetches a normalized component document by registry name.
  """
  def fetch(component) when is_atom(component) do
    case FlintUI.Registry.get(component) do
      nil -> {:error, {:unknown_component, component}}
      %Entry{} = entry -> new(entry)
    end
  end

  @doc """
  Fetches a normalized component document, raising when it is invalid.
  """
  def fetch!(component) when is_atom(component) do
    case fetch(component) do
      {:ok, document} ->
        document

      {:error, reason} ->
        raise ArgumentError, "invalid documentation for #{inspect(component)}: #{inspect(reason)}"
    end
  end

  @doc """
  Builds and validates a normalized document from a registry entry.
  """
  def new(%Entry{} = entry) do
    with {:ok, _moduledoc} <- fetch_moduledoc(entry),
         :ok <- validate_entry_module(entry),
         {:ok, document} <- build(entry) do
      case validate(document) do
        :ok -> {:ok, document}
        {:error, reason} -> {:error, reason}
      end
    end
  end

  @doc """
  Validates a normalized document against its compiled component metadata.
  """
  def validate(%{id: component} = document) when is_atom(component) do
    with :ok <- validate_identity(document),
         :ok <- validate_prose(document),
         :ok <- validate_relations(document),
         :ok <- validate_base_api(document),
         :ok <- validate_styled_api(document),
         :ok <- validate_behavior(document),
         :ok <- validate_parts(document) do
      :ok
    end
  end

  def validate(document) when is_map(document) do
    {:error, {:metadata_mismatch, Map.get(document, :id), %{key: :id, expected: :atom}}}
  end

  defp fetch_moduledoc(entry) do
    case Code.fetch_docs(entry.base) do
      {:docs_v1, _, _, _, %{"en" => doc}, _, _} when is_binary(doc) ->
        if String.trim(doc) == "",
          do: {:error, {:missing_docs, entry.name}},
          else: {:ok, doc}

      {:docs_v1, _, _, _, _, _, _} ->
        {:error, {:missing_docs, entry.name}}

      {:error, reason} ->
        {:error, {:docs_chunk_unavailable, entry.name, reason}}
    end
  end

  defp build(entry) do
    component = entry.name
    keyboard = FlintUI.Docs.keyboard(component)
    prose = FlintUI.Docs.doc_sections(component)
    behavior = FlintUI.Behavior.schema(entry.base)

    case styled_metadata(component) do
      nil ->
        {:error, {:metadata_mismatch, component, :missing_styled_metadata}}

      styled ->
        {:ok,
         %{
           id: component,
           title: FlintUI.Docs.title(component),
           summary: FlintUI.Docs.description(component),
           meta: entry.base.meta(),
           prose: %{prose | sections: prose_sections(prose.sections, keyboard)},
           base_api: %{attrs: FlintUI.Docs.attrs(component), slots: FlintUI.Docs.slots(component)},
           styled_api: %{
             attrs: styled.attrs,
             slots: styled.slots,
             props: Enum.map(entry.props, &prop_row/1),
             content_attrs: Enum.map(entry.content_attrs, &Map.from_struct/1),
             extra_slots: Enum.map(entry.slots, &Map.from_struct/1),
             vars: styled_vars(entry),
             tokens: entry.tokens,
             primitives: entry.primitives
           },
           parts: FlintUI.Docs.parts(component),
           parts_attrs: FlintUI.Docs.parts_attrs(component),
           states: FlintUI.Docs.states(component),
           commands: FlintUI.Docs.commands(component),
           events: FlintUI.Docs.events(component),
           keyboard: keyboard,
           css_vars: FlintUI.Docs.css_vars(component),
           behavior: behavior,
           relations: %{
             related: Entry.related(entry),
             nav_related: Entry.nav_related(entry),
             dependencies: Entry.dependencies(entry)
           },
           base_module: entry.base,
           styled_doc: FlintUI.Docs.styled_doc(entry)
         }}
    end
  end

  defp styled_metadata(component) do
    if Code.ensure_loaded?(FlintUI.Styled) do
      FlintUI.Styled.__components__()[component]
    end
  end

  defp prose_sections(sections, []), do: sections
  defp prose_sections(sections, _keyboard), do: Enum.reject(sections, &(&1.key == :keyboard))

  defp prop_row(prop) do
    prop
    |> Map.from_struct()
    |> Map.put(:hook, Prop.attribute(prop))
    |> Map.put(:boolean, Prop.boolean?(prop))
    |> Map.put(:multi, Prop.multi?(prop))
  end

  defp styled_vars(entry) do
    primitive_vars =
      entry.primitives
      |> Enum.map(&FlintUI.Registry.get_primitive/1)
      |> Enum.reject(&is_nil/1)
      |> Enum.flat_map(& &1.vars)

    Enum.uniq_by(entry.vars ++ primitive_vars, & &1.name)
  end

  defp validate_entry_module(entry) do
    expected_module = FlintUI.API.component_module(entry.name)

    cond do
      entry.base != expected_module ->
        mismatch(entry.name, :base_module, expected_module, entry.base)

      not Code.ensure_loaded?(expected_module) or
          not function_exported?(expected_module, :meta, 0) ->
        mismatch(entry.name, :meta, :component_metadata, :unavailable)

      true ->
        :ok
    end
  end

  defp validate_identity(document) do
    component = document.id
    expected_module = FlintUI.API.component_module(component)

    with :ok <- validate_entry_module(%{name: component, base: document.base_module}) do
      if match?(%FlintUI.Meta{name: ^component}, document.meta) and
           document.meta == expected_module.meta() do
        :ok
      else
        mismatch(component, :meta, expected_module.meta(), document.meta)
      end
    end
  end

  defp validate_prose(document) do
    if is_binary(document.summary) and String.trim(document.summary) != "" and
         is_binary(document.prose.intro) and String.trim(document.prose.intro) != "" do
      :ok
    else
      {:error, {:missing_docs, document.id}}
    end
  end

  defp validate_relations(document) do
    components = FlintUI.Base.components()

    invalid =
      [
        document.relations.related,
        document.relations.nav_related,
        document.relations.dependencies
      ]
      |> List.flatten()
      |> Enum.reject(&(&1 in components and &1 != document.id))
      |> Enum.uniq()

    if invalid == [], do: :ok, else: {:error, {:invalid_relations, document.id, invalid}}
  end

  defp validate_base_api(document) do
    expected_attrs = FlintUI.Docs.attrs(document.id) |> Enum.map(& &1.name) |> Enum.sort()
    actual_attrs = document.base_api.attrs |> Enum.map(& &1.name) |> Enum.sort()
    expected_slots = FlintUI.Docs.slots(document.id) |> Enum.map(& &1.name) |> Enum.sort()
    actual_slots = document.base_api.slots |> Enum.map(& &1.name) |> Enum.sort()

    if actual_attrs == expected_attrs and actual_slots == expected_slots do
      :ok
    else
      mismatch(document.id, :base_api, %{attrs: expected_attrs, slots: expected_slots}, %{
        attrs: actual_attrs,
        slots: actual_slots
      })
    end
  end

  defp validate_styled_api(document) do
    component = document.id
    styled = styled_metadata(component)
    api = document.styled_api

    expected_attrs =
      (Enum.map(api.props, & &1.name) ++ Enum.map(api.content_attrs, & &1.name) ++ [:class, :rest])
      |> Enum.sort()

    actual_attrs = Enum.map(api.attrs, & &1.name) |> Enum.sort()
    compiled_attrs = styled && Enum.map(styled.attrs, & &1.name) |> Enum.sort()

    expected_slots =
      (Enum.map(document.base_api.slots, & &1.name) ++ Enum.map(api.extra_slots, & &1.name))
      |> Enum.sort()

    actual_slots = Enum.map(api.slots, & &1.name) |> Enum.sort()
    compiled_slots = styled && Enum.map(styled.slots, & &1.name) |> Enum.sort()

    cond do
      is_nil(styled) ->
        mismatch(component, :styled_metadata, :available, :unavailable)

      actual_attrs != expected_attrs or actual_attrs != compiled_attrs ->
        mismatch(component, :styled_attrs, expected_attrs, actual_attrs)

      actual_slots != expected_slots or actual_slots != compiled_slots ->
        mismatch(component, :styled_slots, expected_slots, actual_slots)

      not valid_slot_requiredness?(document, styled) ->
        mismatch(component, :slot_requiredness, :registry_and_base, :compiled_metadata)

      true ->
        :ok
    end
  end

  defp valid_slot_requiredness?(document, styled) do
    fills_content? = Enum.any?(document.styled_api.content_attrs, & &1.fills_content)

    expected =
      Map.new(document.base_api.slots ++ document.styled_api.extra_slots, fn slot ->
        required = slot.required and not (slot.name == :inner_block and fills_content?)
        {slot.name, required}
      end)

    actual = Map.new(styled.slots, fn slot -> {slot.name, slot.required} end)
    expected == actual
  end

  defp validate_behavior(document) do
    behavior = FlintUI.Behavior.schema(document.base_module)
    expected_commands = (behavior && Enum.map(behavior.commands, &Atom.to_string(&1.name))) || []
    actual_commands = Enum.map(document.commands, & &1.name)
    expected_events = (behavior && Enum.map(behavior.events, & &1.name)) || []
    actual_events = Enum.map(document.events, & &1.name)

    if document.behavior == behavior and actual_commands == expected_commands and
         actual_events == expected_events do
      :ok
    else
      mismatch(document.id, :behavior, %{commands: expected_commands, events: expected_events}, %{
        commands: actual_commands,
        events: actual_events
      })
    end
  end

  defp validate_parts(document) do
    names = Enum.map(document.parts, & &1.name)
    attr_names = Enum.map(document.parts_attrs, &elem(&1, 0))

    if names != [] and hd(names) == :root and names == attr_names do
      :ok
    else
      mismatch(document.id, :parts, :root_first_and_matching_part_attrs, %{
        parts: names,
        parts_attrs: attr_names
      })
    end
  end

  defp mismatch(component, key, expected, actual) do
    {:error, {:metadata_mismatch, component, %{key: key, expected: expected, actual: actual}}}
  end
end
