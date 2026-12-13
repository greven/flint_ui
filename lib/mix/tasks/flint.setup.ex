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
    """

    use Igniter.Mix.Task

    alias FlintUI.Installer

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
          reset: :boolean
        ]
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      web = Igniter.Libs.Phoenix.web_module(igniter)
      components = Igniter.Libs.Phoenix.web_module_name(igniter, "Components")
      tailwind? = igniter.args.options[:tailwind] == true
      sound? = igniter.args.options[:sound] == true
      js? = Keyword.get(igniter.args.options, :js) != false
      utilities? = Keyword.get(igniter.args.options, :utilities) != false
      jit? = Keyword.get(igniter.args.options, :jit) != false
      runtime? = Keyword.get(igniter.args.options, :runtime) != false
      reset? = Keyword.get(igniter.args.options, :reset, Installer.theme_reset?())

      igniter
      |> Installer.ensure_components_module(components)
      |> Installer.install_theme_css(reset: reset?)
      |> maybe_configure_reset(Keyword.has_key?(igniter.args.options, :reset), reset?)
      |> Installer.import_components(web, components)
      |> maybe_install_js(js?, sound?)
      |> maybe_utilities(utilities?, jit?, runtime?)
      |> maybe_tailwind(tailwind?)
      |> Installer.configure_helpers(helpers_css(tailwind?, utilities?))
    end

    # `--tailwind` keeps the CoreComponents transition classes for the helpers;
    # otherwise the flint utilities carry the transition, or there is none.
    defp helpers_css(true, _utilities?), do: :tailwind
    defp helpers_css(false, true), do: :flint
    defp helpers_css(false, false), do: :none

    defp maybe_install_js(igniter, true, sound?),
      do: Installer.install_js_hooks(igniter, sound: sound?)

    defp maybe_install_js(igniter, false, _sound?), do: igniter

    defp maybe_configure_reset(igniter, true, reset?),
      do: Installer.configure_theme_reset(igniter, reset?)

    defp maybe_configure_reset(igniter, false, _reset?), do: igniter

    defp maybe_utilities(igniter, true, true, true) do
      igniter
      |> Installer.configure_jit(mode: :jit, runtime: true)
      |> Installer.add_jit_route()
      |> Installer.add_jit_layout_link()
      |> Installer.add_assets_build_jit()
    end

    defp maybe_utilities(igniter, true, true, false) do
      igniter
      |> Installer.configure_jit(mode: :jit, runtime: false)
      |> Installer.import_jit_css()
      |> Installer.add_assets_build_jit()
    end

    defp maybe_utilities(igniter, true, false, _runtime?) do
      igniter
      |> Installer.configure_jit(mode: :static, runtime: false)
      |> Installer.install_utilities_css()
    end

    defp maybe_utilities(igniter, false, _jit?, _runtime?) do
      Installer.configure_jit(igniter, mode: :off, runtime: false)
    end

    defp maybe_tailwind(igniter, true), do: Installer.tailwind_bridge(igniter)
    defp maybe_tailwind(igniter, _), do: igniter
  end
end
