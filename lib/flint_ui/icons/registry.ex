defmodule FlintUI.Icons.Registry do
  @moduledoc """
  App-level semantic icons resolved at render time.

  The registry is a name map: a semantic key resolves to the glyph name in the
  active icon set, and then to that set's raw icon class. It emits no CSS and
  embeds no SVG. The host application's icon setup supplies the glyph classes.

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

  That resolves as:

      FlintUI.Icons.resolve(:card, :heroicons)
      #=> "hero-credit-card"

  The value is the upstream glyph name, including a variant suffix when the set
  supports one. The set supplies the class prefix: `lucide-*`, `hero-*`, and
  `ph-*`. The built-in Phosphor mappings use the `-duotone` weight; Heroicons
  use the outline default. Lucide, Heroicons, and Phosphor are the sets that can
  provide these glyphs.

  The active set is application state, not a compile-time global. Pass the
  selected set to `resolve/2`; a LiveView can keep it in assigns and re-render
  when the user changes it. A missing mapping falls back to the default
  `:icon_set`, then Lucide. `resolve!/2` raises instead of returning nil.

  Tailwind cannot see classes built at runtime by itself. Add the resolved
  classes to the icon pipeline, for example with `@source inline(...)`, a
  safelist, or the icon set's plain CSS.
  """

  alias FlintUI.Icons
  alias FlintUI.Icons.Catalog

  @ui_sets [:heroicons, :lucide_icons, :phosphor_icons]
  @classes %{
    lucide_icons: "lucide-",
    heroicons: "hero-",
    phosphor_icons: "ph-"
  }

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

  @doc """
  Resolves a semantic key and set to a raw icon class.

  Returns nil for an unknown key or set. A missing glyph falls back to the
  configured `:icon_set`, then Lucide.
  """
  @spec resolve(atom() | String.t(), Icons.set() | String.t()) :: String.t() | nil
  def resolve(key, set) do
    with key when not is_nil(key) <- normalize_key(key),
         set when not is_nil(set) <- normalize_set(set) do
      map = catalog()

      case resolve_glyph(map, key, set) do
        {resolved_set, glyph} -> class(resolved_set, glyph)
        nil -> nil
      end
    end
  end

  @doc "Like `resolve/2`, but raises when the key or set cannot be resolved."
  @spec resolve!(atom() | String.t(), Icons.set() | String.t()) :: String.t()
  def resolve!(key, set) do
    resolve(key, set) ||
      raise ArgumentError,
            "cannot resolve app icon #{inspect(key)} for set #{inspect(set)}; " <>
              "add it under config :flint_ui, :app_icons"
  end

  defp resolve_glyph(map, key, set) do
    case get_in(map, [key, set]) do
      glyph when is_binary(glyph) ->
        {set, glyph}

      _ ->
        fallback = fallback_set()

        with true <- fallback != set,
             glyph when is_binary(glyph) <- get_in(map, [key, fallback]) do
          {fallback, glyph}
        else
          _ -> nil
        end
    end
  end

  defp fallback_set do
    normalize_set(Application.get_env(:flint_ui, :icon_set)) || :lucide_icons
  end

  defp class(set, glyph), do: Map.fetch!(@classes, set) <> glyph

  defp normalize_key(key) when is_atom(key), do: key

  defp normalize_key(key) when is_binary(key) do
    String.to_existing_atom(key)
  rescue
    ArgumentError -> nil
  end

  defp normalize_key(_key), do: nil

  defp normalize_set(set) do
    case Icons.normalize(set) do
      normalized when normalized in @ui_sets -> normalized
      _ -> nil
    end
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
