defmodule FlintUI.Icons.Registry do
  @moduledoc """
  The name map behind the app-level semantic icon aliases.

  The generated alias stylesheet includes every registry key. `icon_name/1`
  turns a key into its stable `fl-icon-*` class.

  The built-in vocabulary follows Nuxt UI's icon keys. Add application keys or
  override the built-in mappings in configuration:

      config :flint_ui,
        app_icons: %{
          card: %{
            lucide_icons: "credit-card",
            heroicons: "credit-card",
            phosphor_icons: "credit-card-duotone"
          }
        }

  That renders as:

      FlintUI.Icons.icon_name(:card)
      #=> "fl-icon-card"

  The value is the upstream glyph name, including a variant suffix when the set
  supports one. The built-in Phosphor mappings use the `-duotone` weight;
  Heroicons use the outline default. Lucide, Heroicons, and Phosphor are the
  sets that can provide these glyphs.

  The glyph follows `data-icon-set` in the browser. A set without a mapping
  falls back to the default set's glyph, so the alias switches without a
  server round trip and can be applied before the first paint.
  """

  alias FlintUI.Icons
  alias FlintUI.Icons.Catalog

  @ui_sets [:heroicons, :lucide_icons, :phosphor_icons]

  @doc "The merged app-level icon map: built-in catalog plus `:app_icons`."
  @spec catalog() :: %{atom() => %{Icons.set() => String.t()}}
  def catalog do
    merge(Catalog.catalog(), Application.get_env(:flint_ui, :app_icons, %{}))
  end

  @doc "The available app-level semantic keys, sorted."
  @spec keys() :: [atom()]
  def keys, do: catalog() |> Map.keys() |> Enum.sort()

  @doc """
  Reports app-level semantic keys a set cannot supply.
  """
  @spec gaps([Icons.set()]) :: %{Icons.set() => [atom()]}
  def gaps(sets \\ @ui_sets) do
    map = catalog()

    for set <- sets,
        missing = Enum.reject(Map.keys(map), &Map.has_key?(Map.get(map, &1), set)),
        missing != [],
        into: %{},
        do: {set, Enum.sort(missing)}
  end

  defp merge(base, overrides) when is_map(overrides) do
    Enum.reduce(overrides, base, fn
      {key, nil}, acc when is_atom(key) ->
        Map.delete(acc, key)

      {key, mapping}, acc when is_atom(key) and is_map(mapping) ->
        validate_mapping!(key, mapping)

        merged =
          acc
          |> Map.get(key, %{})
          |> Map.merge(mapping)
          |> Enum.reject(fn {_set, glyph} -> is_nil(glyph) end)
          |> Map.new()

        if merged == %{}, do: Map.delete(acc, key), else: Map.put(acc, key, merged)

      {key, _value}, _acc ->
        raise ArgumentError,
              "config :flint_ui, :app_icons: #{inspect(key)} must map to a map or nil"
    end)
  end

  defp merge(_base, overrides) do
    raise ArgumentError,
          "config :flint_ui, :app_icons must be a map, got: #{inspect(overrides)}"
  end

  defp validate_mapping!(key, mapping) do
    Enum.each(mapping, fn
      {set, glyph} when set in @ui_sets and (is_binary(glyph) or is_nil(glyph)) ->
        :ok

      {set, glyph} when is_atom(set) and (is_binary(glyph) or is_nil(glyph)) ->
        raise ArgumentError,
              "config :flint_ui, :app_icons: #{inspect(key)} maps to #{inspect(set)}, " <>
                "which cannot provide app glyphs. Use one of #{inspect(@ui_sets)}."

      {set, glyph} ->
        raise ArgumentError,
              "config :flint_ui, :app_icons: #{inspect(key)} has an invalid mapping " <>
                "#{inspect(set)} => #{inspect(glyph)}; set keys must be atoms and names strings or nil."
    end)
  end
end
