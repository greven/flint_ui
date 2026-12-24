defmodule Mix.Tasks.Flint.Gen.Contracts do
  @shortdoc "Generates the TypeScript behavior contracts from the Elixir schemas"

  @moduledoc """
  Renders `assets/src/contracts.gen.ts` from every component's
  `use FlintUI.Behavior` declaration.

      mix flint.gen.contracts

  The JS hooks import the generated contracts, so the Elixir schema is the
  single source of truth for command names, event names, hook names, and
  server callback dataset keys. `test/behavior_test.exs` pins the generated
  file to the schemas: edit a schema, regenerate, and commit both.
  """

  use Mix.Task

  @path "assets/src/contracts.gen.ts"

  @impl Mix.Task
  def run(_args) do
    Mix.Task.run("compile")

    File.write!(@path, FlintUI.Behavior.contracts_ts())
    Mix.shell().info("Generated #{@path}")
  end
end
