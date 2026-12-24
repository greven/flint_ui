defmodule FlintUI.MixProject do
  use Mix.Project

  def project do
    [
      app: :flint_ui,
      version: "0.1.0",
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      compilers: Mix.compilers() ++ [:flint_theme],
      deps: deps(),
      aliases: aliases(),
      package: package(),
      description: "Phoenix LiveView UI Components"
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{"GitHub" => "https://github.com/greven/flint_ui"},
      files: ~w(
        lib
        priv
        priv/static/flint.js
        priv/static/flint-sound.js
        mix.exs
        package.json
        .formatter.exs
        README.md
        LICENSE.md
        NOTICE.md
      )
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      extra_applications: [:logger]
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      {:phoenix, "~> 1.8.19"},
      {:phoenix_live_view, "~> 1.2.18"},
      {:igniter, "~> 0.8", optional: true},
      {:lazy_html, ">= 0.1.0", only: :test},
      {:ex_doc, "~> 0.40", only: :dev}
    ]
  end

  defp aliases do
    [
      setup: ["deps.get", "assets.setup", "assets.build"],
      "test.integration": ["cmd --cd integration_test mix test"],
      "assets.setup": ["cmd npm install --prefix assets"],
      "assets.build": ["flint.jit", "flint.gen.contracts", "cmd npm run build --prefix assets"],
      "assets.watch": ["cmd npm start --prefix assets"],
      "docs.setup": [
        "deps.get",
        "assets.setup",
        "assets.build",
        "cmd --cd docs mix deps.get",
        "cmd --cd docs mix assets.setup",
        "cmd --cd docs mix assets.build"
      ]
    ]
  end
end
