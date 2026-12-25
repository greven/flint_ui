defmodule FlintUIDocsWeb.Enhancement.Guides do
  @moduledoc false

  alias FlintUI.Docs.Guides, as: GuideManifest
  alias FlintUIDocs.{GuideRenderer, GuideSource}

  def registry(guide_id) when is_binary(guide_id) do
    module = module_for(guide_id)

    if Code.ensure_loaded?(module) and function_exported?(module, :examples, 0) do
      module
    end
  end

  def registry(_guide_id), do: nil

  def get(guide_id, example_id) when is_binary(guide_id) and is_binary(example_id) do
    with module when not is_nil(module) <- registry(guide_id),
         true <- example_id in module.examples() do
      %{module: module, example_id: example_id}
    else
      _ -> nil
    end
  end

  def get(_guide_id, _example_id), do: nil

  def init(guide_id) do
    case registry(guide_id) do
      nil -> %{}
      module -> Map.new(module.examples(), &{&1, module.init(&1)})
    end
  end

  def render(guide_id, example_id, state) do
    with %{module: module} <- get(guide_id, example_id),
         state when not is_nil(state) <- state do
      module.render(example_id, %{state: state})
    else
      _ -> nil
    end
  end

  def handle_event(guide_id, example_id, event, params, state) do
    with %{module: module} <- get(guide_id, example_id),
         example_state when not is_nil(example_state) <- Map.get(state, example_id) do
      module.handle_event(example_id, event, params, example_state)
    else
      _ -> :error
    end
  end

  def validate do
    __DIR__
    |> Path.join("guides/*.ex")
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
    guide_id = module |> Module.split() |> List.last() |> Macro.underscore()

    with {:ok, _guide} <- fetch_guide(module, guide_id),
         :ok <- validate_name(module, guide_id),
         {:ok, canonical_ids} <- canonical_ids(guide_id),
         :ok <- validate_examples(module, guide_id, canonical_ids) do
      validate_callbacks(module, guide_id)
    end
  end

  defp fetch_guide(module, guide_id) do
    case GuideManifest.fetch(guide_id) do
      {:ok, guide} -> {:ok, guide}
      :error -> {:error, {:unknown_guide, module, guide_id}}
    end
  end

  defp validate_name(module, guide_id) do
    if registry(guide_id) == module do
      :ok
    else
      {:error, {:module_name_mismatch, module, module_for(guide_id)}}
    end
  end

  defp canonical_ids(guide_id) do
    {_guide, markdown} = GuideSource.fetch!(guide_id)

    ids =
      for %{type: :example, id: id} <- GuideRenderer.render(markdown), do: id

    {:ok, ids}
  end

  defp validate_examples(module, guide_id, canonical_ids) do
    examples = module.examples()
    duplicates = examples |> Enum.frequencies() |> Enum.filter(fn {_id, count} -> count > 1 end)
    unknown = Enum.find(examples, &(&1 not in canonical_ids))

    cond do
      duplicates != [] ->
        {:error, {:duplicate_example_ids, guide_id, Enum.map(duplicates, &elem(&1, 0))}}

      unknown ->
        {:error, {:unknown_example, guide_id, unknown}}

      true ->
        :ok
    end
  end

  defp validate_callbacks(module, guide_id) do
    if function_exported?(module, :init, 1) and function_exported?(module, :render, 2) and
         function_exported?(module, :handle_event, 4) do
      Enum.reduce_while(module.examples(), :ok, fn example_id, :ok ->
        rendered = module.render(example_id, %{state: module.init(example_id)})

        if match?(%Phoenix.LiveView.Rendered{}, rendered) do
          {:cont, :ok}
        else
          {:halt, {:error, {:invalid_render, guide_id, example_id}}}
        end
      end)
    else
      {:error, {:invalid_enhancement, guide_id, module}}
    end
  rescue
    error ->
      {:error, {:invalid_example, guide_id, Exception.message(error)}}
  end

  defp module_for(guide_id), do: Module.concat(__MODULE__, Macro.camelize(guide_id))

  defp module_for_path(path) do
    path
    |> Path.basename(".ex")
    |> Macro.camelize()
    |> then(&Module.concat(__MODULE__, &1))
  end
end
