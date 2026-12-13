if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Flint.Theme do
    @shortdoc "Refreshes the FlintUI theme and utility stylesheets from the library"

    @moduledoc """
    Overwrites `assets/css/flint.css` with the current library version and
    refreshes the utility layer.

        mix flint.theme

    By default the utility layer uses the JIT pipeline: the task configures the
    `/flint/jit.css` route, links it from the root layout, and wires
    `mix flint.jit` into `assets.build`. Pass `--no-runtime` to keep JIT but
    import a build-time `assets/css/flint-jit.css` instead. Pass `--no-jit` to write and import the
    static `assets/css/flint-utilities.css` sheet instead. Pass
    `--no-utilities` to leave utilities alone, or `--no-reset` to omit the
    minimal base reset from the theme.

    The theme stylesheet is generated: re-running this task overwrites it. Put
    your own token overrides in your app stylesheet after the imports.
    """

    use Igniter.Mix.Task

    alias FlintUI.Installer

    @impl Igniter.Mix.Task
    def info(_argv, _composing) do
      %Igniter.Mix.Task.Info{
        schema: [
          tailwind: :boolean,
          utilities: :boolean,
          jit: :boolean,
          runtime: :boolean,
          reset: :boolean
        ]
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      tailwind? = igniter.args.options[:tailwind]
      utilities? = Keyword.get(igniter.args.options, :utilities) != false
      jit? = Keyword.get(igniter.args.options, :jit) != false
      runtime? = Keyword.get(igniter.args.options, :runtime) != false
      reset? = Keyword.get(igniter.args.options, :reset, Installer.theme_reset?())

      igniter
      |> Installer.install_theme_css(on_exists: :overwrite, reset: reset?)
      |> maybe_configure_reset(Keyword.has_key?(igniter.args.options, :reset), reset?)
      |> maybe_utilities(utilities?, jit?, runtime?)
      |> maybe_tailwind(tailwind?)
    end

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
      |> Installer.install_utilities_css(on_exists: :overwrite)
    end

    defp maybe_utilities(igniter, false, _jit?, _runtime?), do: igniter

    defp maybe_configure_reset(igniter, true, reset?),
      do: Installer.configure_theme_reset(igniter, reset?)

    defp maybe_configure_reset(igniter, false, _reset?), do: igniter

    defp maybe_tailwind(igniter, true), do: Installer.tailwind_bridge(igniter)
    defp maybe_tailwind(igniter, _), do: igniter
  end
end
