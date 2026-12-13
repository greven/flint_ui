if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Flint.Utilities do
    @shortdoc "Configures or refreshes the FlintUI utility layer"

    @moduledoc """
    Installs or refreshes the FlintUI utility layer.

        mix flint.utilities

    By default this enables the JIT pipeline:

      * writes `config :flint_ui, :jit, mode: :jit, runtime: true`,
      * adds `get "/flint/jit.css", FlintUI.JIT.Plug` to the router,
      * links `/flint/jit.css` from the root layout,
      * adds `mix flint.jit` to the `assets.build` alias.

    Nothing is written to `assets/css/flint-utilities.css` in this mode. The JIT
    compiles the classes it finds in your sources.

    Pass `--no-jit` to write the static `assets/css/flint-utilities.css` sheet
    and import it instead. Static mode has no variants.

    Pass `--no-utilities` to turn the generated utility layer off.

    ## Options

      * `--no-jit` - write the static stylesheet instead of enabling JIT.
      * `--no-runtime` - keep JIT but build `assets/css/flint-jit.css` at build
        time instead of serving the runtime endpoint.
      * `--no-utilities` - turn utilities off.
      * `--no-import` - static mode only: write the file but do not add its
        import to `assets/css/app.css`.

    The minimal base reset lives in the generated theme, so this task does not
    write or remove it.
    """

    use Igniter.Mix.Task

    alias FlintUI.Installer

    @impl Igniter.Mix.Task
    def info(_argv, _composing) do
      %Igniter.Mix.Task.Info{
        schema: [
          import: :boolean,
          jit: :boolean,
          runtime: :boolean,
          utilities: :boolean
        ]
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      import? = Keyword.get(igniter.args.options, :import) != false
      utilities? = Keyword.get(igniter.args.options, :utilities) != false
      jit? = Keyword.get(igniter.args.options, :jit) != false
      runtime? = Keyword.get(igniter.args.options, :runtime) != false

      igniter
      |> Installer.install_theme_css(reset: Installer.theme_reset?())
      |> maybe_utilities(utilities?, jit?, runtime?, import?)
    end

    defp maybe_utilities(igniter, true, true, true, _import?) do
      igniter
      |> Installer.configure_jit(mode: :jit, runtime: true)
      |> Installer.add_jit_route()
      |> Installer.add_jit_layout_link()
      |> Installer.add_assets_build_jit()
    end

    defp maybe_utilities(igniter, true, true, false, _import?) do
      igniter
      |> Installer.configure_jit(mode: :jit, runtime: false)
      |> Installer.import_jit_css()
      |> Installer.add_assets_build_jit()
    end

    defp maybe_utilities(igniter, true, false, _runtime?, import?) do
      igniter
      |> Installer.configure_jit(mode: :static, runtime: false)
      |> Installer.install_utilities_css(on_exists: :overwrite, import: import?)
    end

    defp maybe_utilities(igniter, false, _jit?, _runtime?, _import?) do
      Installer.configure_jit(igniter, mode: :off, runtime: false)
    end
  end
end
