defmodule FlintUI.Format.Config do
  @moduledoc false

  @doc false
  def apply!(key, opts, builtin) when is_atom(key) and is_function(builtin, 0) do
    case Application.get_env(:flint_ui, key) do
      nil ->
        builtin.()

      config ->
        config
        |> apply_formatter(key, opts)
        |> normalize_string!(key)
    end
  end

  defp apply_formatter({module, function}, _key, opts)
       when is_atom(module) and is_atom(function) do
    apply(module, function, [opts])
  end

  defp apply_formatter({module, function, args}, _key, opts)
       when is_atom(module) and is_atom(function) and is_list(args) do
    apply(module, function, [opts | args])
  end

  defp apply_formatter(function, _key, opts) when is_function(function, 1) do
    function.(opts)
  end

  defp apply_formatter(config, key, _opts) do
    raise ArgumentError,
          "expected #{inspect(key)} to be {module, function}, {module, function, args}, " <>
            "or a 1-arity function, got: #{inspect(config)}"
  end

  defp normalize_string!(string, _key) when is_binary(string), do: string
  defp normalize_string!({:ok, string}, _key) when is_binary(string), do: string

  defp normalize_string!(other, key) do
    raise ArgumentError,
          "expected the #{inspect(key)} formatter to return a string or {:ok, string}, " <>
            "got: #{inspect(other)}"
  end
end
