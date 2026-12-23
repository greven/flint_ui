defmodule FlintUI.Styled.API do
  @moduledoc """
  Compiles styled components from the registry into `FlintUI.Styled`.

  Mirrors `FlintUI.API` for the headless base components: the registry entry
  (`FlintUI.Registry`) and its EEx template (`priv/templates/styled`) are the
  single source of truth, and the public component function is generated at
  compile time. Unlike the base macro, which builds its AST with `quote`, the
  styled template renders to source text, so the macro parses it back into
  AST with `Code.string_to_quoted!/2`.
  """

  @doc false
  defmacro component(name) when is_atom(name) do
    Code.ensure_compiled!(FlintUI.Registry)

    entry =
      FlintUI.Registry.get(name) ||
        raise ArgumentError, "unknown FlintUI component: #{inspect(name)}"

    Code.ensure_compiled!(entry.base)
    Code.ensure_compiled!(FlintUI.Docs)
    Code.ensure_compiled!(FlintUI.Generator)

    ast =
      name
      |> FlintUI.Generator.component_body()
      |> Code.string_to_quoted!(
        file: Path.join(["priv", "templates", "styled", "#{name}.ex.eex"]),
        line: 1
      )

    quote do
      unquote(ast)
    end
  end
end
