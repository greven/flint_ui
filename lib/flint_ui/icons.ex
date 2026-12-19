defmodule FlintUI.Icons do
  @moduledoc """
  Icon and flag asset sets installed by `mix flint.icons`.

  FlintUI does not ship icon assets. The supported sets are downloaded as
  asset-only dependencies and are exposed through a Tailwind plugin, generated
  plain CSS, or a JIT plugin. Either way, the component contract is unchanged:
  `name` is applied verbatim as a class.

  The generated class names match the upstream conventions:

    * Heroicons — `hero-<name>`, `hero-<name>-solid`, `hero-<name>-mini`,
      `hero-<name>-micro`
    * Lucide — `lucide-<name>`
    * Phosphor — `ph-<name>`, `ph-<name>-thin`, `ph-<name>-light`,
      `ph-<name>-bold`, `ph-<name>-fill`, `ph-<name>-duotone`
    * Simple Icons — `si-<name>`
    * Flag Icons — `flag-<country>` and `flag-<country>-square`

  Phosphor ships every weight as its own SVG geometry, not as a configurable
  stroke. All six weights are installed from one checkout and share the
  upstream file names, so `fill` and `duotone` are separate classes rather than
  a modifier on `ph-<name>`.

  ## Semantic aliases

  Lucide, Heroicons, and Phosphor also generate `fl-icon-<key>` classes for the
  merged app-level vocabulary, including the built-in icons and keys added under
  `:app_icons`. They are written to
  `assets/css/flint-icons.css` and default to Lucide, falling back to the first
  installed set. Put `data-icon-set="heroicons"` on `<html>` or any ancestor to
  switch the semantic icons for that subtree. Set it from an inline `<head>`
  script (or render it on the server), not a hook, so the first paint has the
  selected set. Set `config :flint_ui, :icon_set, :heroicons` to change the
  default. Raw classes such as `name="hero-cube"` keep working unchanged.

  The generated aliases default to the installed semantic sets. Configure the
  sets your app supports to keep that output smaller:

      config :flint_ui, icon_sets: [:lucide_icons]

  Use `icon_name/1` for icons that should follow `data-icon-set`. The browser
  switches the CSS alias without a server round trip.

  Apps can remap alias glyphs:

      config :flint_ui,
        semantic_icons: %{
          close: %{lucide_icons: "x-mark"},
          brand: %{lucide_icons: "badge-check", heroicons: "check-badge"}
        }

  A `nil` mapping removes that set from the key; a `nil` key removes the key.
  Only Lucide, Heroicons, and Phosphor can supply glyphs. Re-run
  `mix flint.icons.generate` after changing the map.

  ## App-level icons

  `:app_icons` adds or overrides keys in the same vocabulary and also generates
  CSS aliases for them; see `FlintUI.Icons.Registry`.
  """

  @sets %{
    heroicons: %{
      dep: :heroicons,
      dep_spec:
        {:heroicons,
         [
           github: "tailwindlabs/heroicons",
           tag: "v2.2.0",
           sparse: "optimized",
           app: false,
           compile: false,
           depth: 1
         ]},
      label: "Heroicons",
      cli: "heroicons",
      license: "MIT",
      source: "https://github.com/tailwindlabs/heroicons",
      version: "v2.2.0",
      classes: "hero-<name>, hero-<name>-solid, hero-<name>-mini, hero-<name>-micro",
      plugin: "heroicons.js",
      css: "flint-heroicons.css",
      dir: "optimized"
    },
    lucide_icons: %{
      dep: :lucide_icons,
      dep_spec:
        {:lucide_icons,
         [
           github: "lucide-icons/lucide",
           tag: "1.72.0",
           sparse: "icons",
           app: false,
           compile: false,
           depth: 1
         ]},
      label: "Lucide",
      cli: "lucide",
      license: "ISC",
      source: "https://github.com/lucide-icons/lucide",
      version: "1.72.0",
      classes: "lucide-<name>",
      plugin: "lucide.js",
      css: "flint-lucide.css",
      dir: "icons",
      dep_aliases: [:lucide]
    },
    phosphor_icons: %{
      dep: :phosphor_icons,
      dep_spec:
        {:phosphor_icons,
         [
           github: "phosphor-icons/core",
           ref: "2b75f3ad12b420c9504ef05df8d2564a28f8500e",
           sparse: "assets",
           app: false,
           compile: false,
           depth: 1
         ]},
      label: "Phosphor",
      cli: "phosphor",
      license: "MIT",
      source: "https://github.com/phosphor-icons/core",
      version: "2.1.1",
      classes: "ph-<name> (regular) and ph-<name>-{thin,light,bold,fill,duotone}",
      plugin: "phosphor.js",
      css: "flint-phosphor.css",
      dir: "assets"
    },
    simple_icons: %{
      dep: :simple_icons,
      dep_spec:
        {:simple_icons,
         [
           github: "simple-icons/simple-icons",
           tag: "16.37.0",
           sparse: "icons",
           app: false,
           compile: false,
           depth: 1
         ]},
      label: "Simple Icons",
      cli: "simple_icons",
      license: "CC0-1.0",
      source: "https://github.com/simple-icons/simple-icons",
      version: "16.37.0",
      classes: "si-<name>",
      plugin: "simple-icons.js",
      css: "flint-simple-icons.css",
      dir: "icons"
    },
    flag_icons: %{
      dep: :flag_icons,
      dep_spec:
        {:flag_icons,
         [
           github: "lipis/flag-icons",
           tag: "v7.6.0",
           sparse: "flags",
           app: false,
           compile: false,
           depth: 1
         ]},
      label: "Flag Icons",
      cli: "flags",
      license: "MIT",
      source: "https://github.com/lipis/flag-icons",
      version: "v7.6.0",
      classes: "flag-<country>, flag-<country>-square",
      plugin: "flag-icons.js",
      css: "flint-flags.css",
      dir: "flags"
    }
  }

  # `simple_icons` and `flags` are deliberately absent because brand marks and
  # flags have no UI meaning.
  @semantic_sets [:heroicons, :lucide_icons, :phosphor_icons]

  @aliases %{
    "hero" => :heroicons,
    "heroicons" => :heroicons,
    "lucide" => :lucide_icons,
    "lucide_icons" => :lucide_icons,
    "lucide-icons" => :lucide_icons,
    "phosphor" => :phosphor_icons,
    "phosphor_icons" => :phosphor_icons,
    "phosphor-icons" => :phosphor_icons,
    "simple" => :simple_icons,
    "simple_icons" => :simple_icons,
    "simple-icons" => :simple_icons,
    "flag" => :flag_icons,
    "flags" => :flag_icons,
    "flag_icons" => :flag_icons,
    "flag-icons" => :flag_icons
  }

  @type set ::
          :heroicons | :lucide_icons | :phosphor_icons | :simple_icons | :flag_icons

  @doc "Every supported set, in a stable order."
  @spec sets() :: [set()]
  def sets, do: [:heroicons, :lucide_icons, :phosphor_icons, :simple_icons, :flag_icons]

  @doc "Returns a set's metadata."
  @spec get!(set()) :: map()
  def get!(set) when is_map_key(@sets, set), do: Map.fetch!(@sets, set)
  def get!(set), do: raise(ArgumentError, "unknown icon set: #{inspect(set)}")

  @doc """
  The upstream page for exactly the assets the task installs.

  A tag-pinned set links to its tag. A set pinned to a commit has no tag to
  link to, so it links to the repository root and is labelled "latest" by
  `version_label/1`.
  """
  @spec source_url(set()) :: String.t()
  def source_url(set) do
    meta = get!(set)
    opts = elem(meta.dep_spec, 1)

    if tag = opts[:tag], do: "#{meta.source}/tree/#{tag}", else: meta.source
  end

  @doc """
  The version label the docs table shows beside the source link.

  Tag-pinned sets show their tag; a set that links to the repository root has
  no tag to name and is labelled `latest`.
  """
  @spec version_label(set()) :: String.t()
  def version_label(set) do
    meta = get!(set)

    if source_url(set) == meta.source, do: "latest", else: meta.version
  end

  @doc "The `mix flint.icons` name for a set."
  @spec cli_name(set()) :: String.t()
  def cli_name(set), do: get!(set).cli

  @doc "Normalizes a CLI name or alias to a set."
  @spec normalize(String.t() | atom()) :: set() | nil
  def normalize(name) when is_atom(name), do: normalize(Atom.to_string(name))

  def normalize(name) when is_binary(name) do
    Map.get(@aliases, name |> String.trim() |> String.downcase())
  end

  def normalize(_name), do: nil

  @doc """
  The semantic icon keys and their glyph names per set.

  Keys come from the merged app-level catalog; an app can remap glyphs or add
  alias-only keys with `config :flint_ui, :semantic_icons, %{...}`.
  """
  @spec semantic() :: %{atom() => %{set() => String.t()}}
  def semantic, do: semantic_map()

  @doc "Every semantic key, sorted."
  @spec semantic_keys() :: [atom()]
  def semantic_keys, do: semantic() |> Map.keys() |> Enum.sort()

  @doc "The upstream file name for a semantic key in a set, or nil."
  @spec semantic_name(set(), atom()) :: String.t() | nil
  def semantic_name(set, key), do: get_in(semantic(), [key, set])

  @doc "The stable CSS alias class for a semantic key, or nil for an unknown key."
  @spec icon_name(atom()) :: String.t() | nil
  def icon_name(key) when is_atom(key) do
    if Map.has_key?(semantic(), key), do: "fl-icon-#{semantic_css_key(key)}"
  end

  @doc """
  The merged app-level semantic icon map.

  Built-in keys follow Nuxt UI's icon vocabulary and can be extended under
  `config :flint_ui, :app_icons`.
  """
  def app_icons, do: FlintUI.Icons.Registry.catalog()

  @doc "The app-level semantic keys, sorted."
  def app_icon_keys, do: FlintUI.Icons.Registry.keys()

  @doc "Reports app-level semantic keys a set cannot supply."
  def app_icon_gaps(sets \\ supported_semantic_sets()),
    do: FlintUI.Icons.Registry.gaps(sets)

  @doc "Whether a set can supply semantic aliases."
  @spec semantic_set?(set()) :: boolean()
  def semantic_set?(set),
    do: Enum.any?(semantic(), fn {_key, names} -> Map.has_key?(names, set) end)

  @doc "The semantic-capable sets, in the same order as `sets/0`."
  @spec semantic_sets() :: [set()]
  def semantic_sets, do: Enum.filter(sets(), &semantic_set?/1)

  @doc """
  The semantic sets enabled by the application.

  Defaults to the semantic sets whose assets are installed. Configure a subset
  with `config :flint_ui, icon_sets: [:lucide_icons]` to keep the generated
  aliases smaller. Set names use the same aliases as `normalize/1`.
  """
  @spec supported_semantic_sets() :: [set()]
  def supported_semantic_sets do
    case Application.get_env(:flint_ui, :icon_sets) do
      nil ->
        physical_semantic_sets()

      sets when is_list(sets) ->
        normalize_icon_sets!(sets)

      sets ->
        raise ArgumentError, "config :flint_ui, :icon_sets must be a list, got: #{inspect(sets)}"
    end
  end

  @doc "The supported semantic sets whose assets are present in the project."
  @spec installed_semantic_sets() :: [set()]
  def installed_semantic_sets do
    Enum.filter(supported_semantic_sets(), &File.dir?(semantic_dir(&1)))
  end

  defp physical_semantic_sets do
    Enum.filter(semantic_sets(), &File.dir?(semantic_dir(&1)))
  end

  defp normalize_icon_sets!(sets) do
    {known, unsupported} =
      Enum.reduce(sets, {[], []}, fn name, {known, unsupported} ->
        case normalize(name) do
          set when set in @semantic_sets -> {[set | known], unsupported}
          _ -> {known, [name | unsupported]}
        end
      end)

    if unsupported != [] do
      raise ArgumentError,
            "config :flint_ui, :icon_sets contains unsupported sets: " <>
              "#{Enum.map_join(Enum.reverse(unsupported), ", ", &inspect/1)}. " <>
              "Use one of #{inspect(@semantic_sets)}."
    end

    Enum.filter(semantic_sets(), &(&1 in known))
  end

  @doc """
  Resolves the default semantic set.

  The configured set wins when it is available; otherwise Lucide, otherwise
  the first available set. Returns nil when no semantic set is available.
  """
  @spec resolve_default([set()], atom() | String.t() | nil) :: set() | nil
  def resolve_default([], _configured), do: nil

  def resolve_default(available, configured) do
    configured = normalize_configured(configured)

    cond do
      configured in available -> configured
      :lucide_icons in available -> :lucide_icons
      true -> hd(available)
    end
  end

  @doc "The default semantic set for this project."
  @spec default_set() :: set() | nil
  def default_set do
    resolve_default(installed_semantic_sets(), Application.get_env(:flint_ui, :icon_set))
  end

  @doc "The generated semantic alias stylesheet name."
  @spec semantic_css_file() :: String.t()
  def semantic_css_file, do: "flint-icons.css"

  @doc "The `@import` line the semantic alias stylesheet needs."
  @spec semantic_import() :: String.t()
  def semantic_import, do: ~s(@import "./#{semantic_css_file()}";)

  @doc "A placeholder written before the semantic aliases are generated."
  @spec semantic_css_stub() :: String.t()
  def semantic_css_stub do
    """
    /* Generated by `mix flint.icons.generate --semantic` for the semantic icon aliases.
     * Run the task after `mix deps.get`; do not edit this file by hand. */
    """
  end

  @doc """
  Generates the semantic alias stylesheet.

  The file defines `fl-icon-<kebab-key>` classes plus the `--fl-icon-<kebab-key>`
  variables they read; a key such as `:chevron_left` becomes
  `.fl-icon-chevron-left`. Variables live on `:root` for the default set and on
  `[data-icon-set="<set>"]` for every installed set, so a theme can switch them
  by setting one attribute on an ancestor.

  Options:

    * `:sets` — the sets to emit; defaults to `installed_semantic_sets/0`
    * `:default` — the default set; defaults to `default_set/0`
    * `:source_dirs` — a map of `set => directory` override, used by tests
  """
  @spec generate_semantic_css(keyword()) :: String.t()
  def generate_semantic_css(opts \\ []) do
    sets = (opts[:sets] || installed_semantic_sets()) |> Enum.filter(&semantic_set?/1)

    if sets == [] do
      ""
    else
      default = opts[:default] || resolve_default(sets, Application.get_env(:flint_ui, :icon_set))
      default = if default in sets, do: default, else: hd(sets)
      entries = semantic_entries(sets, opts)
      keys = entries |> Map.keys() |> Enum.sort()

      if keys == [] do
        ""
      else
        blocks =
          [
            semantic_default_block(entries, keys, default, sets)
            | semantic_set_blocks(sets, entries, keys)
          ]
          |> Enum.reject(&(&1 == ""))

        rules = Enum.map_join(keys, "\n\n", &semantic_rule/1)

        """
        /* Generated by `mix flint.icons.generate --semantic` for the semantic icon aliases.
         * Default: #{get!(default).label} #{version_label(default)} (#{get!(default).license}).
         * Switch a subtree with data-icon-set="<set>"; do not edit by hand. */
        @layer components {
        #{indent(Enum.join(blocks ++ [rules], "\n\n"), 2)}
        }
        """
      end
    end
  end

  @doc """
  Writes the semantic alias stylesheet and returns its path.

  Returns nil when no semantic set is installed; callers should then leave the
  file alone.
  """
  @spec write_semantic_css!(keyword()) :: Path.t() | nil
  def write_semantic_css!(opts \\ []) do
    case generate_semantic_css(opts) do
      "" ->
        nil

      css ->
        output_dir = opts[:output_dir] || "assets/css"
        File.mkdir_p!(output_dir)
        path = Path.join(output_dir, semantic_css_file())
        File.write!(path, css)
        path
    end
  end

  @doc """
  Reports semantic keys a set cannot supply.

  A missing key has no glyph in that set; the default set's glyph is used when
  the subtree selects the incomplete set.
  """
  @spec semantic_gaps(keyword()) :: %{set() => [atom()]}
  def semantic_gaps(opts \\ []) do
    sets = (opts[:sets] || installed_semantic_sets()) |> Enum.filter(&semantic_set?/1)

    for set <- sets,
        missing = Enum.reject(semantic_keys(), &semantic_source(set, &1, opts)),
        missing != [],
        into: %{},
        do: {set, missing}
  end

  @doc "The checkout directory for a set's icon assets."
  @spec semantic_dir(set()) :: Path.t()
  def semantic_dir(set), do: Path.join(deps_path(set), get!(set).dir)

  @doc "The vendor plugin filename for a set."
  def plugin_file(set), do: get!(set).plugin

  @doc "The generated CSS filename for a set."
  def css_file(set), do: get!(set).css

  @doc "The `@plugin` line a host app needs in its stylesheet."
  def plugin_import(set) do
    ~s(@plugin "../vendor/#{Path.rootname(plugin_file(set))}";)
  end

  @doc "The `@import` line a host app needs in its stylesheet."
  def css_import(set), do: ~s(@import "./#{css_file(set)}";)

  @doc "A placeholder written before the plain CSS is generated."
  def css_stub(set) do
    meta = get!(set)

    """
    /* Generated by `mix flint.icons.generate` from #{meta.label} #{meta.version}.
     * Run the task after `mix deps.get`; do not edit this file by hand. */
    """
  end

  @doc "The Tailwind vendor plugin source for a set."
  def plugin_source(set) do
    Path.join([:code.priv_dir(:flint_ui), "templates", "icons", plugin_file(set)])
    |> File.read!()
  end

  @doc """
  Generates the plain CSS for a set.

  Options:

    * `:source_dir` — override the asset directory (useful in tests)
    * `:output_dir` — used by `write_css!/2`
  """
  @spec generate_css(set(), keyword()) :: String.t()
  def generate_css(set, opts \\ []) do
    meta = get!(set)
    dir = opts[:source_dir] || Path.join(deps_path(meta.dep), meta.dir)
    rules = rules(set, dir, opts[:classes])

    """
    /* Generated by `mix flint.icons.generate` from #{meta.label} #{meta.version}.
     * Source: #{meta.source} (#{meta.license}).
     * Do not edit by hand; re-run the task after updating the dependency. */
    @layer components {
    #{indent(Enum.join(rules, "\n\n"), 2)}
    }
    """
  end

  @doc "Writes the generated CSS for each set and returns the written paths."
  @spec write_css!([set()], keyword()) :: [Path.t()]
  def write_css!(sets, opts \\ []) do
    output_dir = opts[:output_dir] || "assets/css"
    File.mkdir_p!(output_dir)

    Enum.map(sets, fn set ->
      path = Path.join(output_dir, css_file(set))
      File.write!(path, generate_css(set, opts))
      path
    end)
  end

  @doc "The sets whose asset dependencies are present in the project."
  def installed_sets do
    Enum.filter(sets(), &File.dir?(deps_path(&1)))
  end

  @doc """
  The sets whose generated CSS is imported by `assets/css/app.css`.

  The compiler uses this to keep regenerating a set even when its generated CSS
  is gitignored and absent from a fresh checkout.
  """
  def css_sets(app_css \\ "assets/css/app.css") do
    case File.read(app_css) do
      {:ok, content} ->
        Enum.filter(sets(), &String.contains?(content, css_import(&1)))

      _ ->
        []
    end
  end

  @doc "The checkout directory for a set's asset dependency."
  @spec deps_path(set() | atom()) :: Path.t()
  def deps_path(set) when is_atom(set) do
    if Map.has_key?(@sets, set) do
      meta = get!(set)

      # Use the checkout root instead of `deps_paths/0`: a `sparse:` git dep
      # reports its sparse subdirectory as its path, which would double `dir`.
      root = Path.join(Mix.Project.deps_path(), Atom.to_string(meta.dep))
      resolve_dep_alias(root, Map.get(meta, :dep_aliases, []))
    else
      Path.join(Mix.Project.deps_path(), Atom.to_string(set))
    end
  end

  defp resolve_dep_alias(root, []), do: root

  defp resolve_dep_alias(root, aliases) do
    if File.dir?(root) do
      root
    else
      Enum.find_value(aliases, root, fn dep ->
        path = Path.join(Mix.Project.deps_path(), Atom.to_string(dep))
        if File.dir?(path), do: path
      end)
    end
  end

  @doc "The installed Flag Icons SVG directory."
  def flag_source_dir, do: Path.join(deps_path(:flag_icons), "flags")

  @doc "The default public directory for copied flag SVGs."
  def flag_public_dir, do: Path.join(["priv", "static", "images", "flags"])

  @doc """
  Copies Flag Icons SVGs into a public directory.

  The 4:3 SVGs become `<code>.svg` and the 1:1 SVGs become `<code>-square.svg`,
  matching the URL the Flag component builds. Pass `:only` to copy a subset and
  `:source`/`:dest` to override the directories. Returns the copied paths.
  """
  @spec copy_flag_assets!(keyword()) :: [Path.t()]
  def copy_flag_assets!(opts \\ []) do
    source = opts[:source] || flag_source_dir()
    dest = opts[:dest] || flag_public_dir()
    only = opts[:only] |> List.wrap() |> Enum.map(&normalize_code/1) |> MapSet.new()

    unless File.dir?(source) do
      raise ArgumentError,
            "Flag Icons assets not found at #{source}. Run `mix deps.get` first."
    end

    for {subdir, suffix} <- [{"4x3", ""}, {"1x1", "-square"}],
        file <- Path.wildcard(Path.join([source, subdir, "*.svg"])),
        code = Path.basename(file, ".svg"),
        copy?(code, only) do
      target = Path.join(dest, "#{code}#{suffix}.svg")
      File.mkdir_p!(Path.dirname(target))
      File.cp!(file, target)
      target
    end
  end

  defp copy?(code, only), do: MapSet.size(only) == 0 or MapSet.member?(only, code)

  defp normalize_code(code) do
    code |> to_string() |> String.trim() |> String.downcase()
  end

  ## Semantic aliases

  defp semantic_map do
    merge_semantic(
      FlintUI.Icons.Registry.catalog(),
      Application.get_env(:flint_ui, :semantic_icons, %{})
    )
  end

  defp merge_semantic(base, overrides) when is_map(overrides) do
    Enum.reduce(overrides, base, fn
      {key, nil}, acc when is_atom(key) ->
        Map.delete(acc, key)

      {key, mapping}, acc when is_atom(key) and is_map(mapping) ->
        validate_semantic_mapping!(key, mapping)

        merged =
          acc
          |> Map.get(key, %{})
          |> Map.merge(mapping)
          |> Enum.reject(fn {_set, name} -> is_nil(name) end)
          |> Map.new()

        if merged == %{}, do: Map.delete(acc, key), else: Map.put(acc, key, merged)

      {key, _value}, _acc ->
        raise ArgumentError,
              "config :flint_ui, :semantic_icons: #{inspect(key)} must map to a map or nil"
    end)
  end

  defp merge_semantic(_base, overrides) do
    raise ArgumentError,
          "config :flint_ui, :semantic_icons must be a map, got: #{inspect(overrides)}"
  end

  defp validate_semantic_mapping!(key, mapping) do
    Enum.each(mapping, fn
      {set, name} when is_atom(set) and (is_binary(name) or is_nil(name)) ->
        unless set in @semantic_sets do
          raise ArgumentError,
                "config :flint_ui, :semantic_icons: #{inspect(key)} maps to #{inspect(set)}, " <>
                  "which cannot provide semantic glyphs. Use one of #{inspect(@semantic_sets)}."
        end

      {set, name} ->
        raise ArgumentError,
              "config :flint_ui, :semantic_icons: #{inspect(key)} has an invalid mapping " <>
                "#{inspect(set)} => #{inspect(name)}; set keys must be atoms and names strings or nil."
    end)
  end

  defp normalize_configured(nil), do: nil
  defp normalize_configured(value) when is_atom(value), do: value
  defp normalize_configured(value) when is_binary(value), do: normalize(value) || value
  defp normalize_configured(_value), do: nil

  defp semantic_entries(sets, opts) do
    for key <- semantic_keys(), set <- sets, reduce: %{} do
      acc ->
        case semantic_source(set, key, opts) do
          nil -> acc
          entry -> Map.update(acc, key, %{set => entry}, &Map.put(&1, set, entry))
        end
    end
  end

  defp semantic_source(set, key, opts) do
    with name when is_binary(name) <- semantic_name(set, key),
         base when is_binary(base) <- semantic_source_dir(set, opts),
         path = semantic_path(set, base, name),
         true <- File.regular?(path) do
      %{svg: semantic_clean(set, File.read!(path))}
    else
      _ -> nil
    end
  end

  defp semantic_source_dir(set, opts) do
    case opts[:source_dirs] do
      %{} = dirs -> Map.get(dirs, set)
      _ -> if File.dir?(semantic_dir(set)), do: semantic_dir(set)
    end
  end

  defp semantic_path(:heroicons, base, name),
    do: Path.join([base, "24", "outline", name <> ".svg"])

  defp semantic_path(:phosphor_icons, base, name),
    do: Path.join([base, phosphor_weight(name), name <> ".svg"])

  defp semantic_path(_set, base, name), do: Path.join(base, name <> ".svg")

  defp phosphor_weight(name) do
    Enum.find(~w(thin light bold fill duotone), "regular", fn weight ->
      String.ends_with?(name, "-" <> weight)
    end)
  end

  defp semantic_clean(:lucide_icons, svg), do: clean_lucide(svg)
  defp semantic_clean(:heroicons, svg), do: clean_heroicons(svg)
  defp semantic_clean(:phosphor_icons, svg), do: clean_phosphor(svg)

  defp semantic_default_block(entries, keys, default, sets) do
    body =
      for key <- keys do
        entry = get_in(entries, [key, default]) || first_semantic_entry(entries, key, sets)
        semantic_var(key, entry)
      end
      |> Enum.join("\n")

    ":root {\n#{body}\n}"
  end

  defp first_semantic_entry(entries, key, sets) do
    Enum.find_value(sets, fn set -> get_in(entries, [key, set]) end)
  end

  defp semantic_set_blocks(sets, entries, keys) do
    Enum.map(sets, fn set ->
      body =
        for key <- keys, entry = get_in(entries, [key, set]) do
          semantic_var(key, entry)
        end
        |> Enum.join("\n")

      if body == "" do
        ""
      else
        "[data-icon-set=\"#{cli_name(set)}\"] {\n#{body}\n}"
      end
    end)
  end

  defp semantic_var(key, %{svg: svg}) do
    "  #{semantic_css_var(key)}: url('data:image/svg+xml;utf8,#{encode_svg(svg)}');"
  end

  defp semantic_rule(key) do
    css_key = semantic_css_key(key)
    css_var = semantic_css_var(key)

    """
    .fl-icon-#{css_key} {
      -webkit-mask: var(#{css_var}) center / contain no-repeat;
      mask: var(#{css_var}) center / contain no-repeat;
      background-color: currentColor;
      display: inline-block;
      width: var(--fl-icon-size, 1.5rem);
      height: var(--fl-icon-size, 1.5rem);
      vertical-align: middle;
    }
    """
  end

  defp semantic_css_key(key) do
    key
    |> Atom.to_string()
    |> Macro.underscore()
    |> String.replace("_", "-")
  end

  defp semantic_css_var(key), do: "--fl-icon-#{semantic_css_key(key)}"

  defp clean_heroicons(svg) do
    svg
    |> strip_newlines()
    |> String.replace(~r/\s(?:width|height)="24"/, "")
  end

  ## Rules

  defp rules(:heroicons, dir, classes) do
    variants()
    |> Enum.flat_map(fn {variant, path, size} ->
      dir
      |> Path.join(path)
      |> svg_files()
      |> Enum.flat_map(fn {name, file} ->
        class = if variant == :outline, do: "hero-#{name}", else: "hero-#{name}-#{variant}"

        if keep?(class, classes), do: [icon_rule(class, File.read!(file), size)], else: []
      end)
    end)
  end

  defp rules(:lucide_icons, dir, classes) do
    dir
    |> svg_files()
    |> Enum.flat_map(fn {name, file} ->
      class = "lucide-#{name}"

      if keep?(class, classes),
        do: [icon_rule(class, file |> File.read!() |> clean_lucide(), "1.5rem")],
        else: []
    end)
  end

  defp rules(:phosphor_icons, dir, classes) do
    phosphor_weights()
    |> Enum.flat_map(fn weight ->
      dir
      |> Path.join(weight)
      |> svg_files()
      |> Enum.flat_map(fn {name, file} ->
        # Upstream file names already carry the weight suffix ("acorn.svg" vs
        # "acorn-duotone.svg"), so the class is the upstream file name.
        class = "ph-#{name}"

        if keep?(class, classes),
          do: [icon_rule(class, file |> File.read!() |> clean_phosphor(), "1.5rem")],
          else: []
      end)
    end)
  end

  defp rules(:simple_icons, dir, classes) do
    dir
    |> svg_files()
    |> Enum.flat_map(fn {name, file} ->
      class = "si-#{name}"

      if keep?(class, classes),
        do: [icon_rule(class, file |> File.read!() |> clean_simple_icon(), "1.25rem")],
        else: []
    end)
  end

  defp rules(:flag_icons, dir, classes) do
    for {shape, subdir, aspect} <- [{"", "4x3", "4 / 3"}, {"-square", "1x1", "1"}] do
      dir
      |> Path.join(subdir)
      |> svg_files()
      |> Enum.flat_map(fn {name, file} ->
        class = "flag-#{name}#{shape}"

        if keep?(class, classes),
          do: [flag_rule(class, File.read!(file), aspect)],
          else: []
      end)
    end
    |> List.flatten()
  end

  defp keep?(_class, nil), do: true
  defp keep?(class, %MapSet{} = classes), do: MapSet.member?(classes, class)
  defp keep?(class, classes), do: class in classes

  defp variants do
    [
      {:outline, "24/outline", "1.5rem"},
      {:solid, "24/solid", "1.5rem"},
      {:mini, "20/solid", "1.25rem"},
      {:micro, "16/solid", "1rem"}
    ]
  end

  defp phosphor_weights, do: ~w(regular thin light bold fill duotone)

  defp icon_rule(class, svg, size) do
    """
    .#{class} {
      --#{class}: url('data:image/svg+xml;utf8,#{encode_svg(svg)}');
      -webkit-mask: var(--#{class}) center / contain no-repeat;
      mask: var(--#{class}) center / contain no-repeat;
      background-color: currentColor;
      display: inline-block;
      width: var(--fl-icon-size, #{size});
      height: var(--fl-icon-size, #{size});
      vertical-align: middle;
    }
    """
  end

  defp flag_rule(class, svg, aspect) do
    """
    .#{class} {
      --#{class}: url('data:image/svg+xml;utf8,#{encode_svg(svg)}');
      background-image: var(--#{class});
      background-repeat: no-repeat;
      background-size: cover;
      background-position: center;
      vertical-align: middle;
      display: inline-block;
      aspect-ratio: #{aspect};
      width: var(--fl-flag-size, 1.5rem);
    }
    """
  end

  ## SVG helpers

  defp svg_files(dir) do
    files = Path.wildcard(Path.join(dir, "*.svg")) |> Enum.sort()

    if files == [] do
      raise ArgumentError,
            "no SVG files found in #{Path.relative_to_cwd(dir)}. " <>
              "Run `mix deps.get` before generating icon CSS."
    end

    Enum.map(files, fn file -> {Path.basename(file, ".svg"), file} end)
  end

  defp clean_lucide(svg) do
    svg
    |> strip_newlines()
    |> String.replace(~r/\s(?:width|height)="24"/, "")
    |> String.replace(~r/stroke-width="2"/, ~s(stroke-width="1.5"))
    |> String.replace(~r/stroke="[^"]+"/, ~s(stroke="currentColor"))
  end

  # Phosphor already inherits `fill="currentColor"` from the root element and
  # carries its second tone as a path-level `opacity`, which the mask keeps as
  # alpha. Only normalize the box and any hard-coded fill.
  defp clean_phosphor(svg) do
    svg
    |> strip_newlines()
    |> String.replace(~r/\s(?:width|height)="\d+"/, "")
    |> String.replace(~r/fill="[^"]+"/, ~s(fill="currentColor"))
  end

  defp clean_simple_icon(svg) do
    svg
    |> strip_newlines()
    |> String.replace(~r/fill="[^"]+"/, ~s(fill="currentColor"))
  end

  defp strip_newlines(svg), do: String.replace(svg, ~r/\r?\n|\r/, "")

  defp encode_svg(svg), do: URI.encode(svg, &URI.char_unreserved?/1)

  defp indent(text, spaces) do
    prefix = String.duplicate(" ", spaces)

    text
    |> String.split("\n")
    |> Enum.map_join("\n", &(prefix <> &1))
  end
end
