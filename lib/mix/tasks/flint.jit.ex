defmodule Mix.Tasks.Flint.Jit do
  @shortdoc "Builds the FlintUI JIT stylesheet artifact"

  @moduledoc """
  Builds the generated stylesheet from the configured JIT mode.

      mix flint.jit

  In `:jit` mode the task scans the configured sources and compiles the tokens
  it finds. In `:static` mode it emits every base utility and plugin rule.

  The result is always written to `priv/flint/jit.css` so releases can serve it
  without source files. When `runtime: false`, the same CSS is also written to
  `assets/css/flint-jit.css` for a regular stylesheet import.

  The task is a no-op when `config :flint_ui, :jit` is absent or `mode: :off`.
  """

  use Mix.Task

  alias FlintUI.JIT
  alias FlintUI.JIT.Config

  @artifact "priv/flint/jit.css"
  @assets_css "assets/css/flint-jit.css"

  @impl Mix.Task
  def run(_args) do
    Mix.Task.run("app.config")

    config = Config.load()

    if Config.enabled?(config) do
      css = JIT.build(config)

      write!(@artifact, css)

      unless config.runtime do
        write!(@assets_css, css)
      end
    end

    :ok
  end

  defp write!(path, content) do
    path |> Path.dirname() |> File.mkdir_p!()
    File.write!(path, content)
  end
end
