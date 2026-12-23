if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Flint.Setup do
    @shortdoc "Sets up FlintUI theming, components, and JS hooks"

    @moduledoc """
    Sets up FlintUI in a Phoenix project:

      * creates `MyAppWeb.Components` (where `mix flint.add` generates wrappers),
      * copies the theme stylesheet to `assets/css/flint.css` and imports it,
      * enables the JIT stylesheet by default: it adds the
        `/flint/jit.css` route, links it from the root layout, and runs
        `mix flint.jit` from `assets.build`,
      * imports `MyAppWeb.Components` into your HTML helpers, so generated
        components are available as `<.button>`, `<.toggle>`, and so on,
      * registers FlintUI's LiveView hooks in `assets/js/app.js`.

    ## Options

      * `--tailwind` - also map the FlintUI tokens onto Tailwind utilities
        (`bg-primary`, `border-default`, …) in `assets/css/app.css`, and use the
        generated `CoreComponents` transition classes in `FlintUI.Helpers`.
      * `--sound` - also register the optional sound bundle
        (`flint-sound.js`) and its `FlintUI.Sound` hook. This only registers the
        hook; mount `<FlintUI.sound_provider enabled={false} theme="default" />`
        once in your layout to use it.
      * `--no-js` - skip the `assets/js/app.js` wiring.
      * `--no-jit` - write the static utility sheet instead of using the JIT
        pipeline. This drops variant support.
      * `--no-runtime` - keep JIT but build `assets/css/flint-jit.css` at build
        time instead of serving the runtime endpoint.
      * `--no-utilities` - do not include the utility layer at all. Utilities
        are included by default; the `fl-` prefix keeps them out of the way.
      * `--no-reset` - omit the minimal base reset from the generated theme.
        The reset sets `box-sizing`, zero initial border widths, and the `body`
        margin; components and border utilities assume it.
      * `--interactive` - ask a few questions instead of reading flags: whether
        your app uses Tailwind, and which icon sets to install (multi-select).
        The icon integration mode follows the Tailwind answer (`--tailwind`
        mode when yes, `--css` when no); with `--css`, sets are registered as
        JIT plugins when setup enables the JIT pipeline (the default), and
        written as plain CSS with `--no-jit`. An explicit `--tailwind` skips
        the question. Empty answers take the defaults, so piped stdin degrades
        to the defaults instead of hanging.
    """

    use Igniter.Mix.Task

    alias FlintUI.{Icons, Installer, Prompt}

    # Lucide is also the default when `mix flint.icons` gets no sets, so the
    # setup prompt defaults to it and leads the menu.
    @default_icon_set :lucide_icons

    @impl Igniter.Mix.Task
    def info(_argv, _composing) do
      %Igniter.Mix.Task.Info{
        schema: [
          tailwind: :boolean,
          sound: :boolean,
          js: :boolean,
          utilities: :boolean,
          jit: :boolean,
          runtime: :boolean,
          reset: :boolean,
          interactive: :boolean
        ]
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      web = Igniter.Libs.Phoenix.web_module(igniter)
      components = Igniter.Libs.Phoenix.web_module_name(igniter, "Components")
      {options, icon_sets} = interactive_answers(igniter)
      tailwind? = options[:tailwind] == true
      sound? = options[:sound] == true
      js? = Keyword.get(options, :js) != false
      utilities? = Keyword.get(options, :utilities) != false
      reset? = Keyword.get(options, :reset, Installer.theme_reset?())

      igniter
      |> Installer.ensure_components_module(components)
      |> Installer.install_theme_css(reset: reset?)
      |> Installer.maybe_configure_theme_reset(options)
      |> Installer.import_components(web, components)
      |> maybe_install_js(js?, sound?)
      |> Installer.configure_utilities(utility_opts(options))
      |> Installer.maybe_tailwind_bridge(options)
      |> Installer.configure_helpers(helpers_css(tailwind?, utilities?))
      |> maybe_install_icons(icon_sets, options)
    end

    # `--interactive` asks what flags cannot say: Tailwind or not, and which
    # icon sets to install. Answers merge into the same options the flags
    # produce; an explicit `--tailwind`/`--no-tailwind` wins over the question.
    defp interactive_answers(igniter) do
      options = igniter.args.options

      if options[:interactive] do
        Prompt.header("FlintUI setup")
        tailwind_asked? = not Keyword.has_key?(options, :tailwind)
        total = if tailwind_asked?, do: 2, else: 1

        tailwind? =
          if tailwind_asked? do
            Prompt.step(1, total)
            Prompt.confirm("Does your app use Tailwind CSS?", tailwind_detected?(igniter))
          else
            options[:tailwind] == true
          end

        Prompt.step(if(tailwind_asked?, do: 2, else: 1), total)

        sets =
          Prompt.multiselect("Which icon sets do you want?", icon_menu(), [
            Icons.cli_name(@default_icon_set)
          ])

        Prompt.summary("Your setup", summary_rows(tailwind?, sets, options))
        {Keyword.put(options, :tailwind, tailwind?), sets}
      else
        {options, []}
      end
    end

    defp summary_rows(tailwind?, sets, options) do
      labels = Map.new(icon_menu(), fn {label, cli} -> {cli, label} end)

      [
        {"Tailwind", if(tailwind?, do: "yes", else: "no")},
        {"Icon sets",
         if(sets == [], do: "none", else: Enum.map_join(sets, ", ", &Map.fetch!(labels, &1)))},
        {"Icons mode", icons_mode_label(tailwind?, utility_mode(options))}
      ]
    end

    defp icons_mode_label(true, _mode), do: "Tailwind plugins"
    defp icons_mode_label(false, :jit), do: "JIT plugins"
    defp icons_mode_label(false, _mode), do: "Plain CSS"

    defp icon_menu do
      ordered = [@default_icon_set | Icons.sets() -- [@default_icon_set]]
      Enum.map(ordered, fn set -> {Icons.get!(set).label, Icons.cli_name(set)} end)
    end

    # The same heuristic `mix flint.icons` uses to pick a default mode.
    defp tailwind_detected?(igniter) do
      case igniter.rewrite.sources["assets/css/app.css"] do
        nil ->
          case File.read("assets/css/app.css") do
            {:ok, content} -> String.contains?(content, "tailwindcss")
            _ -> false
          end

        source ->
          content = Rewrite.Source.get(source, :content)
          String.contains?(content, "tailwindcss") or String.contains?(content, "@plugin")
      end
    end

    defp maybe_install_icons(igniter, [], _options), do: igniter

    defp maybe_install_icons(igniter, sets, options) do
      args =
        if options[:tailwind] == true do
          sets ++ ["--tailwind"]
        else
          # The JIT config setup writes has not been applied yet, so pass the
          # decision through explicitly instead of letting the icons task read
          # the app's current (stale) config.
          jit = if utility_mode(options) == :jit, do: ["--jit"], else: []
          sets ++ ["--css"] ++ jit
        end

      Igniter.compose_task(igniter, Mix.Tasks.Flint.Icons, args)
    end

    # Setup decides the pipeline up front: JIT by default, the static sheet
    # with `--no-jit`, and off with `--no-utilities`.
    defp utility_mode(options) do
      cond do
        Keyword.get(options, :utilities) == false -> :off
        Keyword.get(options, :jit) == false -> :static
        true -> :jit
      end
    end

    defp utility_opts(options) do
      [
        mode: utility_mode(options),
        runtime: Keyword.get(options, :runtime) != false,
        on_exists: :skip
      ]
    end

    # `--tailwind` keeps the CoreComponents transition classes for the helpers;
    # otherwise the flint utilities carry the transition, or there is none.
    defp helpers_css(true, _utilities?), do: :tailwind
    defp helpers_css(false, true), do: :flint
    defp helpers_css(false, false), do: :none

    defp maybe_install_js(igniter, true, sound?),
      do: Installer.install_js_hooks(igniter, sound: sound?)

    defp maybe_install_js(igniter, false, _sound?), do: igniter
  end
end
