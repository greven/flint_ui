defmodule FlintUI.JIT do
  @moduledoc """
  A small JIT compiler for FlintUI utilities and plugin rules.

  The compiler scans configured sources, asks each plugin to extract and resolve
  tokens, applies variants, and serializes the result. It is used by
  `FlintUI.JIT.Plug` in development and by `mix flint.jit` for build artifacts.
  """

  alias FlintUI.JIT.{Config, Serializer, Sources, Variants}

  def compile(opts \\ []) do
    config = if is_map(opts), do: opts, else: Config.load(opts)

    if Config.enabled?(config) do
      tokens = config.sources |> Sources.read() |> extract(config)
      stylesheet(tokens, config)
    else
      ""
    end
  end

  @doc """
  Builds the stylesheet for the configured mode.

  `:jit` scans sources; `:static` emits every plugin rule; `:off` returns an
  empty string.
  """
  def build(opts \\ []) do
    config = if is_map(opts), do: opts, else: Config.load(opts)

    case config.mode do
      :jit -> compile(config)
      :static -> all_rules(config) |> Serializer.stylesheet()
      _ -> ""
    end
  end

  @doc "Every base rule from every plugin, used by static mode."
  def all_rules(opts \\ []) do
    config = if is_map(opts), do: opts, else: Config.load(opts)

    config.plugins
    |> Enum.with_index()
    |> Enum.flat_map(fn {plugin, index} ->
      rules =
        if Code.ensure_loaded?(plugin) and function_exported?(plugin, :all, 0) do
          plugin.all()
        else
          []
        end

      Enum.map(rules, fn rule ->
        rule
        |> Map.put_new(:media, nil)
        |> Map.merge(%{layer: plugin.layer(), plugin: index})
      end)
    end)
  end

  def compile_source(source, opts \\ []) when is_binary(source) do
    config = if is_map(opts), do: opts, else: Config.load(opts)
    tokens = extract([%{path: "source", content: source, stat: nil}], config)
    stylesheet(tokens, config)
  end

  def stylesheet(tokens, opts \\ []) do
    config = if is_map(opts), do: opts, else: Config.load(opts)

    tokens =
      tokens
      |> MapSet.new()
      |> MapSet.union(MapSet.new(config.safelist))

    rules = Enum.flat_map(tokens, &resolve_token(&1, config.plugins))

    Serializer.stylesheet(rules)
  end

  def extract(sources, %{plugins: plugins}) do
    Enum.reduce(sources, MapSet.new(), fn %{content: content}, acc ->
      Enum.reduce(plugins, acc, fn plugin, acc ->
        tokens =
          if Code.ensure_loaded?(plugin) and function_exported?(plugin, :extract, 1) do
            plugin.extract(content)
          else
            []
          end

        Enum.into(tokens, acc)
      end)
    end)
  end

  defp resolve_token(token, plugins) do
    case Variants.parse(token) do
      {:ok, parsed} -> resolve_base(parsed, plugins)
      :error -> []
    end
  end

  defp resolve_base(parsed, plugins) do
    plugins
    |> Enum.with_index()
    |> Enum.find_value(fn {plugin, index} ->
      case plugin.resolve(parsed.base) do
        nil -> nil
        rules -> {plugin, index, List.wrap(rules)}
      end
    end)
    |> case do
      nil ->
        []

      {plugin, index, rules} ->
        Enum.flat_map(rules, fn rule ->
          rule = Map.put_new(rule, :media, nil)

          rule
          |> Variants.apply(parsed)
          |> Enum.map(&Map.merge(&1, %{layer: plugin.layer(), plugin: index}))
        end)
    end
  end
end
