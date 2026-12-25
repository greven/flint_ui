defmodule FlintUIDocsWeb.Enhancement.Components do
  @moduledoc false

  alias FlintUIDocs.ComponentExamples
  alias FlintUIDocsWeb.Enhancement.Controls

  defmacro __using__(opts) do
    component = Keyword.fetch!(opts, :component)

    quote do
      Module.register_attribute(__MODULE__, :flint_enhancement_examples, accumulate: true)
      @flint_enhancement_component unquote(component)
      @before_compile FlintUIDocsWeb.Enhancement.Components
      import FlintUIDocsWeb.Enhancement.Components, only: [example: 2, example: 3]
    end
  end

  defmacro example(id, key, opts \\ []) do
    controls = Keyword.get(opts, :controls, [])
    initial = Keyword.get(opts, :initial, Macro.escape(%{}))

    quote do
      @flint_enhancement_examples %{
        id: unquote(id),
        key: unquote(key),
        controls: unquote(controls),
        initial: unquote(initial)
      }
    end
  end

  defmacro __before_compile__(env) do
    component = Module.get_attribute(env.module, :flint_enhancement_component)

    examples =
      env.module
      |> Module.get_attribute(:flint_enhancement_examples)
      |> Enum.reverse()

    quote do
      def component, do: unquote(component)
      def examples, do: unquote(Macro.escape(examples))
    end
  end

  def registry(component) when is_atom(component) do
    module = module_for(component)

    if Code.ensure_loaded?(module) and function_exported?(module, :component, 0) and
         function_exported?(module, :examples, 0) and module.component() == component do
      module
    end
  end

  def registry(_component), do: nil

  def get(component, example_id) when is_atom(component) and is_binary(example_id) do
    with module when not is_nil(module) <- registry(component),
         spec when not is_nil(spec) <- Enum.find(module.examples(), &(&1.id == example_id)) do
      %{module: module, spec: spec}
    else
      _ -> nil
    end
  end

  def get(_component, _example_id), do: nil

  def init(document) do
    case registry(document.id) do
      nil ->
        %{}

      module ->
        Map.new(module.examples(), fn spec ->
          props = Controls.initial_props(document, spec)
          {spec.id, %{props: props, state: module.init(spec.key)}}
        end)
    end
  end

  def controls(document, spec), do: Controls.resolve(document, spec)

  def code(module, spec, props) do
    if function_exported?(module, :code, 2), do: module.code(spec.key, props)
  end

  def validate do
    __DIR__
    |> Path.join("components/*.ex")
    |> Path.wildcard()
    |> Enum.map(&module_for_path/1)
    |> validate()
  end

  def validate(modules) when is_list(modules) do
    Enum.reduce_while(modules, :ok, fn module, :ok ->
      case validate_module(module) do
        :ok -> {:cont, :ok}
        error -> {:halt, error}
      end
    end)
  end

  def validate_module(module) do
    with {:ok, component} <- component(module),
         :ok <- validate_name(module, component),
         {:ok, document} <- fetch_document(component),
         :ok <- validate_specs(component, module.examples(), document),
         :ok <- validate_callbacks(module, document) do
      :ok
    end
  end

  def validate_specs(component, specs) when is_atom(component) do
    with {:ok, document} <- fetch_document(component) do
      validate_specs(component, specs, document)
    end
  end

  defp component(module) do
    if Code.ensure_loaded?(module) and function_exported?(module, :component, 0) and
         function_exported?(module, :examples, 0) do
      {:ok, module.component()}
    else
      {:error, {:invalid_enhancement, module}}
    end
  end

  defp validate_name(module, component) do
    expected = module_for(component)

    if module == expected do
      :ok
    else
      {:error, {:module_name_mismatch, module, expected}}
    end
  end

  defp fetch_document(component) do
    case FlintUI.Docs.Component.fetch(component) do
      {:ok, document} -> {:ok, document}
      {:error, reason} -> {:error, {:invalid_component, component, reason}}
    end
  end

  defp validate_specs(component, specs, document) do
    with :ok <- validate_unique(component, specs, :id, :duplicate_example_ids),
         :ok <- validate_unique(component, specs, :key, :duplicate_example_keys),
         :ok <- validate_canonical(component, specs, ComponentExamples.ids(document)) do
      :ok
    end
  end

  defp validate_unique(component, specs, field, tag) do
    duplicates =
      specs
      |> Enum.map(&Map.fetch!(&1, field))
      |> Enum.frequencies()
      |> Enum.filter(fn {_value, count} -> count > 1 end)
      |> Enum.map(fn {value, _count} -> value end)

    if duplicates == [] do
      :ok
    else
      {:error, {tag, component, duplicates}}
    end
  end

  defp validate_canonical(component, specs, canonical_ids) do
    case Enum.find(specs, &(&1.id not in canonical_ids)) do
      nil -> :ok
      spec -> {:error, {:unknown_example, component, spec.id}}
    end
  end

  defp validate_callbacks(module, document) do
    component = module.component()

    if function_exported?(module, :init, 1) and function_exported?(module, :render, 2) do
      Enum.reduce_while(module.examples(), :ok, fn spec, :ok ->
        case validate_example(module, document, spec) do
          :ok -> {:cont, :ok}
          error -> {:halt, error}
        end
      end)
    else
      {:error, {:invalid_enhancement, component, module}}
    end
  end

  defp validate_example(module, document, spec) do
    component = module.component()
    props = Controls.initial_props(document, spec)
    state = module.init(spec.key)

    rendered =
      module.render(spec.key, %{example_id: spec.id, props: props, state: state})

    code = if function_exported?(module, :code, 2), do: module.code(spec.key, props)

    cond do
      not match?(%Phoenix.LiveView.Rendered{}, rendered) ->
        {:error, {:invalid_render, component, spec.id}}

      not is_nil(code) and (not is_binary(code) or String.trim(code) == "") ->
        {:error, {:invalid_code, component, spec.id}}

      true ->
        :ok
    end
  rescue
    error ->
      {:error, {:invalid_example, module.component(), spec.id, Exception.message(error)}}
  end

  defp module_for(component) do
    Module.concat(__MODULE__, component |> Atom.to_string() |> Macro.camelize())
  end

  defp module_for_path(path) do
    path
    |> Path.basename(".ex")
    |> Macro.camelize()
    |> then(&Module.concat(__MODULE__, &1))
  end
end
