defmodule Mix.Tasks.Flint.Tokens.Audit do
  use Mix.Task

  @shortdoc "Audits token usage, theme overrides, and hardcoded values"

  @moduledoc """
  Audits the app's token usage and theme overrides.

      mix flint.tokens.audit
      mix flint.tokens.audit lib assets/css --strict
      mix flint.tokens.audit --contrast --unused --json

  Reads the installed theme (`assets/css/flint.css`) plus the configured
  sources, then reports undefined tokens, theme and palette overrides that
  break the contract, missing `extra_hues` hooks, a stale theme, hardcoded
  values, and optionally unused tokens and low-contrast labels.

  Errors exit non-zero. Warnings too when `--strict` is passed, which is the
  form to use in CI:

      mix flint.tokens.audit --strict --contrast

  Options:

    * `--theme PATH` — the installed theme (default `assets/css/flint.css`).
    * `--json` — print one JSON object instead of the report.
    * `--strict` — treat warnings as failures.
    * `--unused` — report tokens nothing references.
    * `--contrast` — check palette label contrast against AA.
    * `--no-raw` — skip hardcoded color and length detection.

  Paths default to `config :flint_ui, :audit, paths: ["lib", "assets"]`.
  """

  @switches [
    theme: :string,
    json: :boolean,
    strict: :boolean,
    unused: :boolean,
    contrast: :boolean,
    raw: :boolean
  ]

  @aliases [t: :theme]

  @impl Mix.Task
  def run(args) do
    Mix.Task.run("app.config")

    {opts, paths, invalid} = OptionParser.parse(args, strict: @switches, aliases: @aliases)

    if invalid != [] do
      Mix.raise("Unknown option(s): #{Enum.map_join(invalid, ", ", &elem(&1, 0))}")
    end

    opts =
      Application.get_env(:flint_ui, :audit, [])
      |> Keyword.merge(opts)
      |> then(&if(paths == [], do: &1, else: Keyword.put(&1, :paths, paths)))

    result = FlintUI.Tokens.Audit.run(opts)
    print(result, opts)

    strict? = Keyword.get(opts, :strict, false)

    if result.counts.error > 0 or (strict? and result.counts.warning > 0) do
      exit({:shutdown, 1})
    end

    :ok
  end

  defp print(result, opts) do
    if Keyword.get(opts, :json, false) do
      IO.puts(
        JSON.encode!(%{theme: result.theme, counts: result.counts, findings: result.findings})
      )
    else
      Mix.shell().info("FlintUI token audit")
      Mix.shell().info("  theme  #{result.theme.path} (#{status(result.theme)})")

      Enum.each(result.findings, fn finding ->
        Mix.shell().info(
          "  #{String.pad_trailing(to_string(finding.severity), 7)} #{location(finding)}  #{finding.message}"
        )
      end)

      Mix.shell().info("")
      Mix.shell().info(summary(result.counts))
    end
  end

  defp status(%{installed: true}), do: "current"
  defp status(_), do: "library default"

  defp location(%{file: nil}), do: "project"
  defp location(%{file: file, line: nil}), do: file
  defp location(%{file: file, line: line}), do: "#{file}:#{line}"

  defp summary(%{error: 0, warning: 0, info: 0}), do: "No token issues found."

  defp summary(%{error: errors, warning: warnings, info: info}) do
    "#{errors} errors, #{warnings} warnings, #{info} info"
  end
end
