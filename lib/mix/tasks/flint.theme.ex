if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Flint.Theme do
    @shortdoc "Refreshes the FlintUI theme and utility stylesheets from the library"

    @moduledoc """
    Overwrites `assets/css/flint.css` with the current library version and
    refreshes the utility layer.

        mix flint.theme
        mix flint.theme --no-jit
        mix flint.theme --jit --no-runtime

    Without utility flags the task refreshes per the current configuration: a
    static (or unconfigured) project gets `assets/css/flint-utilities.css`
    rewritten, while a project on the JIT pipeline or with utilities turned
    off is left alone. The flags switch the pipeline:

      * `--jit` — enable the JIT pipeline: it configures the `/flint/jit.css`
        route, links it from the root layout, and wires `mix flint.jit` into
        `assets.build`.
      * `--no-runtime` — keep JIT but import a build-time
        `assets/css/flint-jit.css` instead of serving the runtime endpoint.
        Requires the JIT pipeline (pass `--jit` to switch to it).
      * `--no-jit` — write and import the static
        `assets/css/flint-utilities.css` sheet instead. Static mode has no
        variants. Add `--no-import` to write the sheet without importing it.
      * `--no-utilities` — turn the utility layer off.

    Pass `--no-reset` to omit the minimal base reset from the theme, or
    `--tailwind` to also map the FlintUI tokens onto Tailwind utilities.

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
          reset: :boolean,
          import: :boolean
        ]
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      options = igniter.args.options
      reset? = Keyword.get(options, :reset, Installer.theme_reset?())

      igniter
      |> Installer.install_theme_css(on_exists: :overwrite, reset: reset?)
      |> Installer.maybe_configure_theme_reset(options)
      |> configure_utilities(options)
      |> Installer.maybe_tailwind_bridge(options)
    end

    # No utility flags refreshes per the current configuration; the flags
    # switch the pipeline.
    defp configure_utilities(igniter, options) do
      cond do
        Keyword.get(options, :utilities) == false ->
          Installer.configure_utilities(igniter, mode: :off)

        Keyword.get(options, :jit) == false ->
          Installer.configure_utilities(igniter,
            mode: :static,
            import: Keyword.get(options, :import) != false
          )

        Keyword.get(options, :jit) == true or
            (Keyword.has_key?(options, :runtime) and current_utility_mode() == :jit) ->
          Installer.configure_utilities(igniter,
            mode: :jit,
            runtime: Keyword.get(options, :runtime, true)
          )

        Keyword.has_key?(options, :runtime) ->
          Igniter.add_warning(
            igniter,
            "`--runtime` only applies to the JIT pipeline; pass `--jit` to switch to it."
          )

        Keyword.get(options, :utilities) == true and current_utility_mode() == :off ->
          Igniter.add_warning(
            igniter,
            "Utilities are turned off; pass `--jit` or `--no-jit` to enable a pipeline."
          )

        true ->
          Installer.configure_utilities(igniter,
            mode: :keep,
            import: Keyword.get(options, :import) != false
          )
      end
    end

    defp current_utility_mode do
      case Application.get_env(:flint_ui, :jit) do
        nil -> :static
        config when is_list(config) -> Keyword.get(config, :mode, :static)
        _ -> :off
      end
    end
  end
end
