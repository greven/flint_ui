defmodule FlintUI.IntegrationTest.MixProject do
  use Mix.Project

  def project do
    [
      app: :flint_ui_integration_test,
      version: "0.1.0",
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases()
    ]
  end

  def application do
    [extra_applications: [:logger]]
  end

  def cli do
    [preferred_envs: [setup: :test]]
  end

  defp elixirc_paths(:test), do: ["test/support"]
  defp elixirc_paths(_), do: []

  # Keep every generated-host dependency here so mix.lock is a complete,
  # reproducible lockfile for the disposable applications.
  defp deps do
    [
      {:flint_ui, path: "..", override: true},
      {:igniter, "~> 0.8"},
      {:phoenix, "~> 1.8.19"},
      {:phoenix_html, "~> 4.1"},
      {:phoenix_live_reload, "~> 1.2"},
      {:phoenix_live_view, "~> 1.2.18"},
      {:lazy_html, ">= 0.1.0"},
      {:esbuild, "~> 0.10", runtime: false},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},
      {:dns_cluster, "~> 0.2.0"},
      {:bandit, "~> 1.5"}
    ]
  end

  defp aliases do
    [
      setup: [
        "deps.get --locked",
        "deps.compile",
        "cmd --cd .. mix deps.get --locked",
        "cmd --cd .. mix deps.compile",
        "cmd --cd .. npm ci --prefix assets --no-audit --no-fund",
        "cmd --cd .. mix assets.build"
      ]
    ]
  end
end
