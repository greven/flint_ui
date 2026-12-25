defmodule FlintUIDocs.MixProject do
  use Mix.Project

  def project do
    [
      app: :flint_ui_docs,
      version: "0.1.0",
      elixir: "~> 1.17",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      compilers: [:phoenix_live_view] ++ Mix.compilers() ++ [:flint_docs_theme],
      listeners: [Phoenix.CodeReloader]
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {FlintUIDocs.Application, []},
      extra_applications: [:logger, :runtime_tools]
    ]
  end

  def cli do
    [
      preferred_envs: [precommit: :test]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
  defp deps do
    [
      {:flint_ui, path: ".."},
      {:phoenix, "~> 1.8.19"},
      {:phoenix_html, "~> 4.4"},
      {:phoenix_live_view, "~> 1.2.18"},
      {:phoenix_live_reload, "~> 1.2", only: :dev},
      {:swoosh, "~> 1.16"},
      {:req, "~> 0.7"},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},
      {:dns_cluster, "~> 0.3"},
      {:bandit, "~> 1.5"},
      {:gettext, "~> 1.0"},
      {:mdex, "~> 0.15"},
      {:lumis_wasm_heex, "~> 0.26"},
      {:lumis_wasm_elixir, "~> 0.26"},
      {:lumis_wasm_bash, "~> 0.26"},
      {:lumis_wasm_css, "~> 0.26"},
      {:file_system, "~> 1.1"},
      {:lazy_html, ">= 0.1.0", only: :test},
      {:esbuild, "~> 0.10", runtime: Mix.env() == :dev},
      {:igniter, "~> 0.9", only: [:dev, :test]},
      {:lucide_icons,
       github: "lucide-icons/lucide",
       tag: "1.95.0",
       sparse: "icons",
       app: false,
       compile: false,
       depth: 1},
      {:heroicons,
       github: "tailwindlabs/heroicons",
       tag: "v2.2.0",
       sparse: "optimized",
       app: false,
       compile: false,
       depth: 1},
      {:phosphor_icons,
       github: "phosphor-icons/core",
       ref: "2b75f3ad12b420c9504ef05df8d2564a28f8500e",
       sparse: "assets",
       app: false,
       compile: false,
       depth: 1},
      {:flag_icons,
       github: "lipis/flag-icons",
       tag: "v7.6.0",
       sparse: "flags",
       app: false,
       compile: false,
       depth: 1}
    ]
  end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      setup: ["deps.get", "assets.setup", "assets.build"],
      "assets.setup": ["esbuild.install --if-missing"],
      "assets.build": ["flint.jit", "compile", "esbuild docs", "esbuild css"],
      "assets.deploy": ["esbuild docs --minify", "esbuild css --minify", "phx.digest"],
      precommit: ["compile --warnings-as-errors", "deps.unlock --unused", "format", "test"]
    ]
  end
end
