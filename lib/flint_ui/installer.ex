if Code.ensure_loaded?(Igniter) do
  defmodule FlintUI.Installer do
    @moduledoc false

    alias FlintUI.{Generator, Icons, Utilities}

    @theme_css "assets/css/flint.css"
    @utilities_css "assets/css/flint-utilities.css"
    @app_css "assets/css/app.css"
    @app_js "assets/js/app.js"
    @flint_js_import ~s(import {hooks as flintHooks} from "flint_ui")
    @sound_js_import ~s(import {hooks as soundHooks} from "flint_ui/sound")

    @doc "Creates the generated components module if it does not exist."
    def ensure_components_module(igniter, module) do
      Igniter.Project.Module.find_and_update_or_create_module(
        igniter,
        module,
        "use Phoenix.Component",
        fn zipper -> {:ok, zipper} end
      )
    end

    @doc """
    Writes the theme stylesheet and imports it from the app stylesheet.

    Defaults to leaving an existing `flint.css` untouched (`:skip`); pass
    `on_exists: :overwrite` to refresh it from the library. Pass `reset: false`
    to omit the minimal base reset.
    """
    def install_theme_css(igniter, opts \\ []) do
      on_exists = Keyword.get(opts, :on_exists, :skip)
      reset? = Keyword.get(opts, :reset, true)

      igniter
      |> Igniter.create_new_file(@theme_css, Generator.theme_source(reset: reset?),
        on_exists: on_exists
      )
      |> import_theme_css()
    end

    @doc "Adds `@import \"./flint.css\";` to the app stylesheet."
    def import_theme_css(igniter) do
      append_app_css(igniter, ~s(@import "./flint.css";))
    end

    @doc """
    Writes the utility stylesheet and imports it from the app stylesheet.

    Defaults to leaving an existing `flint-utilities.css` untouched (`:skip`);
    pass `on_exists: :overwrite` to refresh it from the library.
    """
    def install_utilities_css(igniter, opts \\ []) do
      on_exists = Keyword.get(opts, :on_exists, :skip)
      import? = Keyword.get(opts, :import, true)

      igniter =
        Igniter.create_new_file(igniter, @utilities_css, Utilities.source(), on_exists: on_exists)

      if import?, do: import_utilities_css(igniter), else: igniter
    end

    @doc "Adds `@import \"./flint-utilities.css\";` to the app stylesheet."
    def import_utilities_css(igniter) do
      append_app_css(igniter, ~s(@import "./flint-utilities.css";))
    end

    @doc """
    Whether the utility layer uses the static stylesheet managed by setup/update.

    An unconfigured project keeps the legacy static install. Once `:jit` is
    configured, only `mode: :static` uses the static sheet; `mode: :jit` builds
    the JIT stylesheet and `mode: :off` disables utilities.
    """
    def static_utilities? do
      case Application.get_env(:flint_ui, :jit) do
        nil -> true
        config when is_list(config) -> Keyword.get(config, :mode) == :static
        _ -> false
      end
    end

    @doc """
    Configures the JIT pipeline in `config.exs`.

    Pass `mode: :static` for a build-time sheet without variants, or
    `mode: :jit` (the default) for runtime/source scanning.
    """
    def configure_jit(igniter, opts \\ []) do
      mode = Keyword.get(opts, :mode, :jit)
      runtime = Keyword.get(opts, :runtime, mode == :jit)
      sources = Keyword.get(opts, :sources, ["lib"])

      Igniter.Project.Config.configure_group(
        igniter,
        "config.exs",
        :flint_ui,
        [:jit],
        [
          {[:mode], mode},
          {[:runtime], runtime},
          {[:sources], sources}
        ]
      )
    end

    @doc """
    Configures or refreshes the utility layer.

    The `:mode` option selects the pipeline:

      * `:jit` — the JIT pipeline; `runtime: true` (the default) serves the
        stylesheet from the `/flint/jit.css` route, `runtime: false` imports a
        build-time `assets/css/flint-jit.css` instead. Both wire
        `mix flint.jit` into `assets.build`.
      * `:static` — writes the static `assets/css/flint-utilities.css` sheet.
      * `:off` — turns the utility layer off.
      * `:keep` (the default) — refreshes per the current configuration:
        static (or unconfigured) projects get the sheet rewritten, JIT and
        off projects are left alone.

    Options: `:runtime` (JIT only), `:import` (static sheet import, default
    true), and `:on_exists` (static sheet, default `:overwrite`).
    """
    def configure_utilities(igniter, opts \\ []) do
      case Keyword.get(opts, :mode, :keep) do
        :keep ->
          if static_utilities?() do
            install_utilities_css(igniter, utilities_opts(opts))
          else
            igniter
          end

        :jit ->
          enable_jit(igniter, Keyword.get(opts, :runtime, true))

        :static ->
          igniter
          |> configure_jit(mode: :static, runtime: false)
          |> install_utilities_css(utilities_opts(opts))

        :off ->
          configure_jit(igniter, mode: :off, runtime: false)
      end
    end

    defp enable_jit(igniter, true) do
      igniter
      |> configure_jit(mode: :jit, runtime: true)
      |> add_jit_route()
      |> add_jit_layout_link()
      |> add_assets_build_jit()
    end

    defp enable_jit(igniter, false) do
      igniter
      |> configure_jit(mode: :jit, runtime: false)
      |> import_jit_css()
      |> add_assets_build_jit()
    end

    defp utilities_opts(opts) do
      [
        on_exists: Keyword.get(opts, :on_exists, :overwrite),
        import: Keyword.get(opts, :import, true)
      ]
    end

    @doc """
    Records which CSS classes `FlintUI.Helpers.show/2` and `hide/2` should use.

    `:tailwind` keeps the generated `CoreComponents` transition classes,
    `:flint` uses the `fl-*` utilities, and `:none` toggles visibility without a
    transition.
    """
    def configure_helpers(igniter, css) when css in [:tailwind, :flint, :none] do
      Igniter.Project.Config.configure_group(
        igniter,
        "config.exs",
        :flint_ui,
        [:helpers],
        [{[:css], css}]
      )
    end

    @doc """
    Records whether the generated theme includes the minimal reset.

    The preference lives under `:flint_ui, :theme` so `mix flint.theme` and
    `mix flint.update` keep the opted-out state.
    """
    def configure_theme_reset(igniter, reset?) do
      Igniter.Project.Config.configure_group(
        igniter,
        "config.exs",
        :flint_ui,
        [:theme],
        [{[:reset], reset?}]
      )
    end

    @doc "Whether the generated theme includes the minimal reset."
    def theme_reset? do
      :flint_ui
      |> Application.get_env(:theme, [])
      |> Keyword.get(:reset, true)
    end

    @doc "Records the reset preference when `--reset`/`--no-reset` was passed."
    def maybe_configure_theme_reset(igniter, options) do
      if Keyword.has_key?(options, :reset) do
        configure_theme_reset(igniter, Keyword.get(options, :reset, true))
      else
        igniter
      end
    end

    @doc "Registers an icon set as a JIT plugin."
    def configure_icon_set(igniter, set) do
      Igniter.Project.Config.configure_new(
        igniter,
        "config.exs",
        :flint_ui,
        [:jit, :icon_sets, set],
        true
      )
    end

    @doc "Adds the JIT stylesheet route to the Phoenix router."
    def add_jit_route(igniter) do
      Igniter.Libs.Phoenix.add_scope(
        igniter,
        "/",
        ~s(get "/flint/jit.css", FlintUI.JIT.Plug, []),
        placement: :before
      )
    end

    @doc "Adds `@import \"./flint-jit.css\";` to the app stylesheet."
    def import_jit_css(igniter) do
      append_app_css(igniter, ~s(@import "./flint-jit.css";))
    end

    @doc "Adds a `<link>` to the JIT endpoint in the root layout."
    def add_jit_layout_link(igniter) do
      candidates = [
        "lib/*_web/components/layouts/root.html.heex",
        "lib/*/components/layouts/root.html.heex",
        "lib/*_web/templates/layout/root.html.heex"
      ]

      rewritten_layouts =
        igniter.rewrite.sources
        |> Map.keys()
        |> Enum.filter(
          &String.ends_with?(&1, [
            "components/layouts/root.html.heex",
            "templates/layout/root.html.heex"
          ])
        )

      path =
        candidates
        |> Enum.flat_map(&Path.wildcard/1)
        |> Enum.concat(rewritten_layouts)
        |> Enum.uniq()
        |> Enum.find(&Igniter.exists?(igniter, &1))

      cond do
        is_nil(path) ->
          Igniter.add_notice(
            igniter,
            ~s(Add <link rel="stylesheet" href="/flint/jit.css" /> to your root layout.)
          )

        true ->
          Igniter.update_file(igniter, path, fn source ->
            content = Rewrite.Source.get(source, :content)

            if String.contains?(content, "/flint/jit.css") do
              source
            else
              case Regex.run(~r/<head[^>]*>/, content, return: :index) do
                [{start, length}] ->
                  at = start + length

                  updated =
                    binary_part(content, 0, at) <>
                      ~s(\n    <link rel="stylesheet" href="/flint/jit.css" />) <>
                      binary_part(content, at, byte_size(content) - at)

                  Rewrite.Source.update(source, :content, updated)

                nil ->
                  source
              end
            end
          end)
      end
    end

    @doc "Runs `mix flint.jit` before the app's `assets.build` alias."
    def add_assets_build_jit(igniter) do
      Igniter.Project.TaskAliases.add_alias(igniter, "assets.build", "flint.jit",
        if_exists: :prepend
      )
    end

    @doc """
    Appends a line to the app stylesheet when it is not already there.

    Falls back to a notice with the exact line when the host does not use the
    standard `assets/css/app.css` path.
    """
    def append_app_css(igniter, line) do
      path = @app_css

      if Igniter.exists?(igniter, path) do
        Igniter.update_file(igniter, path, fn source ->
          content = Rewrite.Source.get(source, :content)

          if String.contains?(content, line) do
            source
          else
            Rewrite.Source.update(
              source,
              :content,
              String.trim_trailing(content) <> "\n\n" <> line <> "\n"
            )
          end
        end)
      else
        Igniter.add_notice(igniter, "Add `#{line}` to your main stylesheet.")
      end
    end

    @doc "Adds the asset-only dependency for an icon set."
    def add_icon_dep(igniter, set) do
      %{dep_spec: dep} = Icons.get!(set)

      Igniter.Project.Deps.add_dep(igniter, dep, on_exists: :skip, yes?: true)
    end

    @doc "Writes the Tailwind vendor plugin for an icon set."
    def install_icon_plugin(igniter, set) do
      path = "assets/vendor/#{Icons.plugin_file(set)}"

      Igniter.create_new_file(igniter, path, Icons.plugin_source(set), on_exists: :skip)
    end

    @doc "Writes a placeholder for an icon set's generated plain CSS."
    def install_icon_css_stub(igniter, set) do
      path = Path.join("assets/css", Icons.css_file(set))

      Igniter.create_new_file(igniter, path, Icons.css_stub(set), on_exists: :skip)
    end

    @doc "Writes a placeholder for the generated semantic icon aliases."
    def install_semantic_css_stub(igniter) do
      path = Path.join("assets/css", Icons.semantic_css_file())

      Igniter.create_new_file(igniter, path, Icons.semantic_css_stub(), on_exists: :skip)
    end

    @doc "Adds the scanned-icon compiler to the project's compiler list."
    def add_icon_compiler(igniter) do
      Igniter.Project.MixProject.update(igniter, :project, [:compilers], fn
        nil ->
          {:ok, {:code, "Mix.compilers() ++ [:flint_icons]"}}

        zipper ->
          source = Macro.to_string(zipper.node)

          cond do
            String.contains?(source, ":flint_icons") ->
              {:ok, zipper}

            Igniter.Code.List.list?(zipper) ->
              Igniter.Code.List.append_to_list(zipper, :flint_icons)

            true ->
              {:warning,
               """
               Add `:flint_icons` to your compilers in mix.exs:

                   compilers: Mix.compilers() ++ [:flint_icons]
               """}
          end
      end)
    end

    @doc "Stores the scanner's source globs and safelist in config.exs."
    def configure_icon_scanner(igniter, opts) do
      igniter =
        case opts[:source_globs] do
          globs when is_list(globs) and globs != [] ->
            Igniter.Project.Config.configure_new(
              igniter,
              "config.exs",
              :flint_ui,
              [:icon_source_globs],
              globs
            )

          _ ->
            igniter
        end

      case opts[:safelist] do
        safelist when is_list(safelist) and safelist != [] ->
          Igniter.Project.Config.configure_new(
            igniter,
            "config.exs",
            :flint_ui,
            [:icon_safelist],
            safelist
          )

        _ ->
          igniter
      end
    end

    @doc "Maps FlintUI tokens onto Tailwind utilities in the app stylesheet."
    def tailwind_bridge(igniter) do
      bridge = Generator.tailwind_bridge_source()
      path = @app_css

      if Igniter.exists?(igniter, path) do
        Igniter.update_file(igniter, path, fn source ->
          content = Rewrite.Source.get(source, :content)

          if String.contains?(content, "--fl-color-primary") do
            source
          else
            Rewrite.Source.update(
              source,
              :content,
              String.trim_trailing(content) <> "\n\n" <> bridge
            )
          end
        end)
      else
        Igniter.add_notice(igniter, "Add the FlintUI `@theme` bridge to your stylesheet.")
      end
    end

    @doc "Applies the Tailwind bridge when `--tailwind` was passed."
    def maybe_tailwind_bridge(igniter, options) do
      if options[:tailwind], do: tailwind_bridge(igniter), else: igniter
    end

    @doc "Imports the generated components module into the app's HTML helpers."
    def import_components(igniter, web_module, components_module) do
      import_in_html_helpers(igniter, web_module, components_module)
    end

    @doc """
    Imports `FlintUI.Helpers` into the app's HTML helpers.

    This is the replacement for the `show/2`, `hide/2`, and translation helpers
    that `phx.new` generates in `MyAppWeb.CoreComponents`, so the module can be
    deleted once its components are replaced.
    """
    def import_helpers(igniter, web_module) do
      import_in_html_helpers(igniter, web_module, FlintUI.Helpers)
    end

    defp import_in_html_helpers(igniter, web_module, module) do
      {exists?, igniter} = Igniter.Project.Module.module_exists(igniter, web_module)

      if exists? do
        Igniter.Project.Module.find_and_update_module!(igniter, web_module, fn zipper ->
          with {:ok, zipper} <- Igniter.Code.Function.move_to_defp(zipper, :html_helpers, 0),
               {:ok, zipper} <- Igniter.Code.Common.move_to_do_block(zipper) do
            {:ok,
             Igniter.Code.Common.add_code(zipper, "import #{inspect(module)}", placement: :after)}
          else
            _ -> {:ok, zipper}
          end
        end)
      else
        Igniter.add_notice(
          igniter,
          "Import #{inspect(module)} where your HTML helpers are defined."
        )
      end
    end

    @doc """
    Registers FlintUI's LiveView hooks in `assets/js/app.js`.

    Adds the core import and merges `...flintHooks` into the `LiveSocket`
    `hooks` option. Pass `sound: true` to also import the optional sound bundle
    and merge `...soundHooks`.

    The patch is deliberately conservative: when `app.js` does not look like a
    plain `new LiveSocket(..., {...})` with an object `hooks:` value, it leaves
    the file alone and adds a notice with the exact snippet instead.
    """
    def install_js_hooks(igniter, opts \\ []) do
      sound? = Keyword.get(opts, :sound, false)

      if Igniter.exists?(igniter, @app_js) do
        igniter =
          Igniter.update_file(igniter, @app_js, fn source ->
            content =
              source
              |> Rewrite.Source.get(:content)
              |> maybe_add_sound_import(sound?)
              |> ensure_import(~s(from "flint_ui"), @flint_js_import)
              |> register_hooks(sound?)

            Rewrite.Source.update(source, :content, content)
          end)

        content = rewritten_content(igniter, @app_js)

        igniter =
          if String.contains?(content, "...flintHooks") do
            igniter
          else
            Igniter.add_notice(igniter, manual_js_notice(sound?))
          end

        if sound? do
          Igniter.add_notice(igniter, sound_provider_notice())
        else
          igniter
        end
      else
        Igniter.add_notice(igniter, missing_js_notice(sound?))
      end
    end

    defp rewritten_content(igniter, path) do
      case igniter.rewrite.sources[path] do
        nil -> ""
        source -> Rewrite.Source.get(source, :content)
      end
    end

    defp ensure_import(content, needle, line) do
      if String.contains?(content, needle), do: content, else: line <> "\n" <> content
    end

    defp maybe_add_sound_import(content, true),
      do: ensure_import(content, ~s(from "flint_ui/sound"), @sound_js_import)

    defp maybe_add_sound_import(content, false), do: content

    defp register_hooks(content, sound?) do
      spread = if sound?, do: "...flintHooks, ...soundHooks", else: "...flintHooks"

      cond do
        String.contains?(content, "...flintHooks") and
            (not sound? or String.contains?(content, "...soundHooks")) ->
          content

        String.contains?(content, "...flintHooks") and sound? ->
          String.replace(content, "...flintHooks", "...flintHooks, ...soundHooks", global: false)

        String.contains?(content, "hooks:") ->
          add_to_hooks_object(content, spread)

        true ->
          add_hooks_option(content, spread)
      end
    end

    # `hooks: {` already exists: inject the spreads right after the brace.
    defp add_to_hooks_object(content, spread) do
      case Regex.run(~r/hooks:\s*\{/, content, return: :index) do
        [{start, _length} | _] ->
          rest = binary_part(content, start, byte_size(content) - start)

          case :binary.match(rest, "{") do
            {brace, _} ->
              at = start + brace + 1

              binary_part(content, 0, at) <>
                spread <> ", " <> binary_part(content, at, byte_size(content) - at)

            :nomatch ->
              content
          end

        nil ->
          content
      end
    end

    # No `hooks:` key: add one as the first option of the LiveSocket call.
    defp add_hooks_option(content, spread) do
      case :binary.match(content, "new LiveSocket(") do
        {pos, _length} ->
          rest = binary_part(content, pos, byte_size(content) - pos)

          case :binary.match(rest, "{") do
            {brace, _} ->
              at = pos + brace + 1
              insertion = "\n  hooks: {#{spread}},"

              binary_part(content, 0, at) <>
                insertion <> binary_part(content, at, byte_size(content) - at)

            :nomatch ->
              content
          end

        :nomatch ->
          content
      end
    end

    defp manual_js_notice(sound?) do
      hooks = if sound?, do: "{...flintHooks, ...soundHooks}", else: "{...flintHooks}"

      imports =
        if sound? do
          """
          import {hooks as flintHooks} from "flint_ui"
          import {hooks as soundHooks} from "flint_ui/sound"
          """
        else
          """
          import {hooks as flintHooks} from "flint_ui"
          """
        end

      """
      Register FlintUI's hooks where you construct LiveSocket:

      #{imports}
      let liveSocket = new LiveSocket("/live", Socket, {hooks: #{hooks}})
      """
    end

    defp missing_js_notice(sound?) do
      "assets/js/app.js was not found. " <> manual_js_notice(sound?)
    end

    defp sound_provider_notice do
      """
      The sound hook is registered, but nothing plays until you mount it once in \
      your shared layout:

          <FlintUI.sound_provider enabled={false} theme="default" />
      """
    end
  end
end
