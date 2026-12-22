defmodule Mix.Tasks.Flint.Icons.Generate do
  @shortdoc "Generates plain CSS for installed FlintUI icon sets"

  @moduledoc """
  Writes plain CSS for the icon and flag assets in `deps/`.

      mix flint.icons.generate lucide
      mix flint.icons.generate heroicons simple_icons flags
      mix flint.icons.generate --all

  By default every icon in the selected sets is emitted. To match the classes
  actually used in your app, add `--scan`:

      mix flint.icons.generate lucide --scan
      mix flint.icons.generate --all --scan --safelist lucide-wifi

  `--scan` reads the default source globs (`lib/**/*.{ex,exs,heex,eex,leex}`,
  `assets/js/**/*.{js,ts,tsx}`, and `priv/**/*.{heex,eex}`) and emits only the
  names found there. Dynamic names are invisible to the scanner; add them with
  `--safelist` or list them with `--only`. Both accept full class names such as
  `lucide-house` or `flag-pt-square`.

  The task also writes `assets/css/flint-icons.css`, the stable `fl-icon-*`
  aliases for the merged app-level vocabulary. That file always contains all
  semantic keys (including keys from `:app_icons` and `:semantic_icons`),
  ignores `--only` and `--scan`, and is skipped when no Lucide, Heroicons, or
  Phosphor checkout is installed. Use `--semantic` to skip the per-set CSS and
  write only the semantic stylesheet:

      mix flint.icons.generate --semantic

  Every app-level icon has a CSS alias, so `data-icon-set` switches it without
  a server round trip.

  The semantic stylesheet follows `config :flint_ui, icon_sets` when it is set,
  so an app that supports one set does not pay for aliases from the others.

  Output defaults to `assets/css/flint-<set>.css`. Run the task again after
  updating an asset dependency.

  ## Flag assets

  Pass `--assets` to copy the Flag Icons SVGs into `priv/static/images/flags`
  instead of writing CSS:

      mix flint.icons.generate flags --assets
      mix flint.icons.generate flags --assets --only pt,us,br

  The 4:3 files become `<code>.svg` and the 1:1 files become
  `<code>-square.svg`, matching the URL the Flag component builds from `code`
  and `shape`, so dynamic flags need no class and no safelist.
  `priv/static/images` is already in the default Phoenix `Plug.Static`
  allowlist. Pass `--dest` to copy elsewhere and set
  `config :flint_ui, flag_path: "/..."` to match; `--source` overrides the
  installed Flag Icons directory. `--assets` accepts only `--only`, `--source`,
  and `--dest`, and only for the `flags` set. `mix flint.icons flags --assets`
  queues this mode automatically; re-run it after updating the `flag_icons`
  dependency.
  """

  use Mix.Task

  alias FlintUI.Icons
  alias FlintUI.Icons.Scanner

  @impl Mix.Task
  def run(args) do
    {options, positional, invalid} =
      OptionParser.parse(args,
        strict: [
          all: :boolean,
          output: :string,
          scan: :boolean,
          semantic: :boolean,
          assets: :boolean,
          dest: :string,
          source: :keep,
          safelist: :keep,
          only: :keep
        ],
        aliases: [a: :all, o: :output]
      )

    if invalid != [] do
      Mix.raise("Invalid option(s): #{Enum.map_join(invalid, ", ", &elem(&1, 0))}")
    end

    if options[:assets] do
      copy_assets(positional, options)
    else
      write_css(positional, options)
    end
  end

  defp write_css(positional, options) do
    output_dir = options[:output] || "assets/css"

    if options[:semantic] do
      write_semantic(output_dir)
    else
      sets = resolve_sets(positional, options)
      classes = classes(options)

      if is_struct(classes, MapSet) and MapSet.size(classes) == 0 do
        Mix.shell().info(
          "No icon classes found in the scanned source; the generated CSS will be empty. " <>
            "Add dynamic names with --safelist."
        )
      end

      write(sets, output_dir, classes: classes)
      write_semantic(output_dir)
    end
  end

  defp copy_assets(positional, options) do
    validate_assets!(positional, options)

    source =
      case values(options, :source) do
        [] -> nil
        [single] -> single
        _ -> Mix.raise("Pass `--source` at most once with `--assets`.")
      end

    try do
      paths =
        Icons.copy_flag_assets!(
          only: values(options, :only),
          source: source,
          dest: options[:dest]
        )

      dest = options[:dest] || Icons.flag_public_dir()
      Mix.shell().info("Copied #{length(paths)} flag SVGs to #{dest}")
    rescue
      error in ArgumentError -> Mix.raise(Exception.message(error))
    end
  end

  defp validate_assets!(positional, options) do
    if options[:all] do
      Mix.raise("`--assets` cannot be combined with `--all`; it copies the flags set only.")
    end

    if positional != [] and
         not Enum.all?(names_to_sets(positional), &(&1 == :flag_icons)) do
      Mix.raise("`--assets` is only available for the `flags` set.")
    end

    for {key, flag} <- [
          scan: "--scan",
          safelist: "--safelist",
          semantic: "--semantic",
          output: "--output"
        ],
        Keyword.has_key?(options, key) do
      Mix.raise("`#{flag}` cannot be combined with `--assets`.")
    end

    :ok
  end

  defp write_semantic(output_dir) do
    case Icons.write_semantic_css!(output_dir: output_dir) do
      nil ->
        Mix.shell().info("No semantic icon sets installed; skipped flint-icons.css.")

      path ->
        Mix.shell().info("Generated #{Path.relative_to_cwd(path)}")
        report_semantic_gaps()
    end
  end

  defp report_semantic_gaps do
    for {set, keys} <- Icons.semantic_gaps() do
      missing = Enum.map_join(keys, ", ", &"`#{&1}`")

      Mix.shell().info(
        "#{Icons.get!(set).label} has no semantic glyph for #{missing}; " <>
          "the default set's glyph is used in its scoped block."
      )
    end
  end

  defp write(sets, output_dir, opts) do
    try do
      paths = Icons.write_css!(sets, Keyword.put(opts, :output_dir, output_dir))

      Mix.shell().info("Generated #{Enum.map_join(paths, ", ", &Path.relative_to_cwd/1)}")
    rescue
      error in ArgumentError -> Mix.raise(Exception.message(error))
    end
  end

  defp classes(options) do
    only = values(options, :only)
    safelist = values(options, :safelist)
    scanned? = options[:scan] || only != [] || safelist != []

    cond do
      not scanned? ->
        nil

      options[:scan] ->
        source_globs = values(options, :source)
        source_globs = if source_globs == [], do: Scanner.default_globs(), else: source_globs

        Scanner.scan(source_globs, safelist: safelist)
        |> add_classes(only)

      true ->
        MapSet.new(safelist ++ only)
    end
  end

  defp add_classes(classes, only) do
    Enum.reduce(only, classes, &MapSet.put(&2, &1))
  end

  defp values(options, key) do
    options
    |> Keyword.get_values(key)
    |> List.flatten()
    |> Enum.filter(&is_binary/1)
    |> Enum.flat_map(&String.split(&1, ",", trim: true))
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp resolve_sets(positional, options) do
    cond do
      options[:all] ->
        Icons.sets()

      positional != [] ->
        names_to_sets(positional)

      true ->
        installed =
          case Icons.css_sets() do
            [] -> Icons.installed_sets()
            css_sets -> css_sets
          end

        if installed == [] do
          Mix.raise(
            "No icon assets found in deps/. Run `mix flint.icons` first, or " <>
              "`mix deps.get` after adding an asset dependency."
          )
        end

        installed
    end
  end

  defp names_to_sets(names) do
    {sets, unknown} =
      Enum.reduce(names, {[], []}, fn name, {sets, unknown} ->
        case Icons.normalize(name) do
          nil -> {sets, unknown ++ [name]}
          set -> {sets ++ [set], unknown}
        end
      end)

    if unknown != [] do
      Mix.raise(
        "Unknown icon set(s): #{Enum.join(unknown, ", ")}. " <>
          "Available: #{Enum.map_join(Icons.sets(), ", ", &Icons.cli_name/1)}."
      )
    end

    Enum.uniq(sets)
  end
end
