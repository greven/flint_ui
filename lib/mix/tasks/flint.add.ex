if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Flint.Add do
    @shortdoc "Generates styled FlintUI components into your app"

    @moduledoc """
    Generates one or more styled FlintUI components into `MyAppWeb.Components`.

        mix flint.add button
        mix flint.add button toggle
        mix flint.add --all

    The generated wrapper is thin: it declares the extra attributes, maps them onto
    the `data-*` hooks the theme targets, and delegates behavior to the headless
    component. Styling lives in the theme stylesheet (see `mix flint.setup`).

    `--all` generates enough code that Igniter cannot display the diff, so it
    implies `--yes` and writes the changes without the preview prompt.

    A component that is already generated is left alone with a notice. Use
    `mix flint.update` to refresh it from the library.

    ## Replacing CoreComponents

    `mix flint.add input` and `mix flint.add list` also remove the matching
    function from `MyAppWeb.CoreComponents` when it is there. Both modules would
    otherwise be imported into your HTML helpers, and two functions with the same
    name make `<.input>` or `<.list>` ambiguous. For the input, the private
    `error/1` helper is removed too when nothing else uses it. Existing templates
    keep working; pass `field`, `type`, `options`, and the rest exactly as before.

    The list wrapper is a compatibility shim and is not part of the documented
    component catalog. `--all` generates it alongside the catalog components so
    existing `<.list>` call sites keep working; use `item_group` and `item` for
    new rows.

    `mix flint.add --all` also moves `show/2`, `hide/2`, `translate_error/1`, and
    `translate_errors/2` to `FlintUI.Helpers` and adds `import FlintUI.Helpers`
    to your HTML helpers. Delete `MyAppWeb.CoreComponents` once its remaining
    functions are replaced.
    """

    use Igniter.Mix.Task

    alias FlintUI.{Generator, Installer, Styled}
    alias Sourceror.Zipper

    @impl Igniter.Mix.Task
    def info(_argv, _composing) do
      %Igniter.Mix.Task.Info{
        positional: [{:components, [optional: true, rest: true]}],
        schema: [all: :boolean],
        aliases: [a: :all]
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      igniter = force_yes_if_all(igniter)
      positional = igniter.args.positional[:components] || []
      {names, unknown} = resolve(positional, igniter.args.options)

      cond do
        unknown != [] ->
          Igniter.add_issue(igniter, """
          Unknown component(s): #{Enum.join(unknown, ", ")}.
          Available: #{available()}.
          """)

        names == [] ->
          Igniter.add_issue(
            igniter,
            "No components given. Try `mix flint.add button` or `mix flint.add --all`."
          )

        true ->
          add_components(igniter, names)
      end
    end

    defp force_yes_if_all(igniter) do
      if igniter.args.options[:all] do
        options = Keyword.put(igniter.args.options, :yes, true)
        %{igniter | args: %{igniter.args | options: options}}
      else
        igniter
      end
    end

    defp resolve(positional, options) do
      if options[:all] do
        {Styled.names(), []}
      else
        resolve_names(positional)
      end
    end

    defp resolve_names(positional) do
      Enum.reduce(positional, {[], []}, fn input, {names, unknown} ->
        case Enum.find(Styled.names(), &(Atom.to_string(&1) == input)) do
          nil -> {names, unknown ++ [input]}
          name -> {names ++ [name], unknown}
        end
      end)
    end

    defp available, do: Enum.map_join(Styled.names(), ", ", &to_string/1)

    # Adds every requested wrapper in one module update. `find_and_update_module`
    # formats the whole file, so adding components one at a time would reparse
    # and re-emit the growing module once per component.
    defp add_components(igniter, names) do
      module = Igniter.Libs.Phoenix.web_module_name(igniter, "Components")

      igniter =
        if igniter.args.options[:all] do
          replace_core_helpers(igniter)
        else
          igniter
        end

      igniter =
        Enum.reduce(names, igniter, fn name, igniter -> replace_core_component(igniter, name) end)

      igniter
      |> Installer.ensure_components_module(module)
      |> add_missing(module, names)
    end

    defp add_missing(igniter, module, names) do
      {igniter, existing, path} = existing_components(igniter, module)
      {to_add, already} = Enum.split_with(names, &(not MapSet.member?(existing, &1)))

      igniter =
        Enum.reduce(already, igniter, fn name, igniter ->
          Igniter.add_notice(igniter, """
          #{name} is already generated in #{inspect(module)}. Run
          `mix flint.update #{name}` to refresh it from the library.
          """)
        end)

      case to_add do
        [] ->
          igniter

        names ->
          source = Enum.map_join(names, "\n\n", &Generator.component_source/1)
          statements = attach_root_comments(Sourceror.parse_string!(source))

          igniter
          |> Igniter.Project.Module.find_and_update_module!(module, fn zipper ->
            {:ok, Igniter.Code.Common.add_code(zipper, statements, placement: :after)}
          end)
          |> sync_markers(path)
      end
    end

    # Igniter inserts a block with leading comments as a single parenthesized
    # expression, which puts the marker before the `(` instead of before the
    # wrapper. Move the root comments onto the first and last statements so the
    # block flattens into the module body like any other top-level statements.
    defp attach_root_comments({:__block__, meta, statements}) do
      leading = Keyword.get(meta, :leading_comments, [])
      trailing = Keyword.get(meta, :trailing_comments, [])
      meta = Keyword.drop(meta, [:leading_comments, :trailing_comments])

      statements =
        statements
        |> add_leading(leading)
        |> add_trailing(trailing)

      {:__block__, meta, statements}
    end

    defp attach_root_comments(node), do: node

    defp add_leading([{form, meta, args} | rest], comments) when is_list(meta) do
      comments = comments ++ Keyword.get(meta, :leading_comments, [])
      [{form, Keyword.put(meta, :leading_comments, comments), args} | rest]
    end

    defp add_leading(statements, _comments), do: statements

    defp add_trailing(statements, comments) do
      case Enum.reverse(statements) do
        [{form, meta, args} | rest] when is_list(meta) ->
          comments = Keyword.get(meta, :trailing_comments, []) ++ comments

          Enum.reverse([
            {form, Keyword.put(meta, :trailing_comments, comments), args} | rest
          ])

        _ ->
          statements
      end
    end

    # The formatter runs while the module is updated, so the marker hash must be
    # taken from the formatted rewrite source, not from the source we inserted.
    defp sync_markers(igniter, nil), do: igniter

    defp sync_markers(igniter, path) do
      case Rewrite.source(igniter.rewrite, path) do
        {:ok, source} ->
          content = Rewrite.Source.get(source, :content)
          synced = Generator.sync_hashes(content)

          if synced == content do
            igniter
          else
            Igniter.update_file(igniter, path, fn source ->
              Rewrite.Source.update(source, :content, synced)
            end)
          end

        _ ->
          igniter
      end
    end

    # One scan of the module AST is enough; checking each name with
    # `move_to_def/3` would walk the growing module once per component.
    defp existing_components(igniter, module) do
      case Igniter.Project.Module.find_module(igniter, module) do
        {:ok, {igniter, source, zipper}} ->
          names =
            zipper
            |> Zipper.node()
            |> Macro.prewalk(MapSet.new(), fn
              {:def, _, [{name, _, args}, _body]} = node, acc
              when is_atom(name) and is_list(args) ->
                {node, MapSet.put(acc, name)}

              node, acc ->
                {node, acc}
            end)
            |> elem(1)

          {igniter, names, Rewrite.Source.get(source, :path)}

        {:error, igniter} ->
          {igniter, MapSet.new(), nil}
      end
    end

    # Phoenix's generated `<.input>` and FlintUI's generated `<.input>` would be
    # imported from two modules at once, which makes every call ambiguous. The
    # input and list are CoreComponents parity targets that already exist in a
    # new Phoenix app.
    defp replace_core_component(igniter, name) do
      components = Igniter.Libs.Phoenix.web_module_name(igniter, "Components")

      case name do
        :input -> replace_core(igniter, :input, 1, true, components)
        :list -> replace_core(igniter, :list, 1, false, components)
        :table -> replace_core(igniter, :table, 1, false, components)
        _ -> igniter
      end
    end

    # `--all` is the full migration: the generated wrappers replace the Phoenix
    # components, and `FlintUI.Helpers` replaces the module-level helpers. Move
    # the helpers too, or importing both modules would make `show/2` and
    # `translate_error/1` ambiguous.
    defp replace_core_helpers(igniter) do
      core = Igniter.Libs.Phoenix.web_module_name(igniter, "CoreComponents")

      case Igniter.Project.Module.find_module(igniter, core) do
        {:ok, {igniter, source, _zipper}} ->
          content = Rewrite.Source.get(source, :content)
          helpers = [show: 2, hide: 2, translate_error: 1, translate_errors: 2]

          if Enum.any?(helpers, fn {name, _arity} ->
               String.match?(content, ~r/def #{name}\(/)
             end) do
            igniter =
              Enum.reduce(helpers, igniter, fn {name, arity}, igniter ->
                replace_core(igniter, name, arity, false, FlintUI.Helpers)
              end)

            Installer.import_helpers(igniter, Igniter.Libs.Phoenix.web_module(igniter))
          else
            igniter
          end

        {:error, igniter} ->
          igniter
      end
    end

    defp replace_core(igniter, name, arity, remove_error?, target) do
      core = Igniter.Libs.Phoenix.web_module_name(igniter, "CoreComponents")

      case Igniter.Project.Module.find_module(igniter, core) do
        {:ok, {igniter, source, _zipper}} ->
          content = Rewrite.Source.get(source, :content)

          if String.match?(content, ~r/def #{name}\(/) do
            igniter
            |> Igniter.Project.Module.find_and_update_module(
              core,
              &remove_core_function(&1, name, arity, remove_error?)
            )
            |> case do
              {:ok, igniter} ->
                Igniter.add_notice(igniter, """
                Removed `#{name}/#{arity}` from #{inspect(core)}. Use #{inspect(target)} for the \
                replacement.\
                """)

              {:error, igniter} ->
                igniter
            end
          else
            igniter
          end

        {:error, igniter} ->
          igniter
      end
    end

    defp remove_core_function(zipper, name, arity, remove_error?) do
      case Zipper.node(zipper) do
        {:__block__, meta, statements} ->
          {:ok,
           Zipper.replace(
             zipper,
             {:__block__, meta, remove_function(statements, name, arity, remove_error?)}
           )}

        _ ->
          {:ok, zipper}
      end
    end

    defp remove_function(statements, name, arity, remove_error?) do
      indices =
        for {statement, index} <- Enum.with_index(statements),
            function_definition?(statement, name, arity),
            do: index

      case indices do
        [] ->
          statements

        _ ->
          first = List.first(indices)
          last = List.last(indices)
          start = declaration_start(statements, first)

          statements
          |> Enum.with_index()
          |> Enum.reject(fn {_statement, index} -> index >= start and index <= last end)
          |> Enum.map(fn {statement, _index} -> statement end)
          |> maybe_remove_unused_error(remove_error?)
      end
    end

    # The removed function's `@doc`, `@spec`, `@impl`, `attr`, and `slot`
    # declarations sit directly above its first clause. Remove them together so
    # they do not attach to the next function.
    defp declaration_start(statements, index) when index > 0 do
      if declaration?(Enum.at(statements, index - 1)) do
        declaration_start(statements, index - 1)
      else
        index
      end
    end

    defp declaration_start(_statements, 0), do: 0

    defp declaration?({:@, _, _}), do: true
    defp declaration?({:attr, _, args}) when is_list(args), do: true
    defp declaration?({:slot, _, args}) when is_list(args), do: true
    defp declaration?(_statement), do: false

    defp maybe_remove_unused_error(statements, false), do: statements
    defp maybe_remove_unused_error(statements, true), do: remove_unused_error(statements)

    # The private error helper only existed for the core input. Keep it when a
    # customized module still calls it somewhere else.
    defp remove_unused_error(statements) do
      case Enum.split_with(statements, &function_definition?(&1, :error, 1)) do
        {[_ | _], rest} ->
          if Enum.any?(rest, &calls_function?(&1, :error, 1)), do: statements, else: rest

        _ ->
          statements
      end
    end

    defp calls_function?(ast, name, arity) do
      {_ast, found} =
        Macro.prewalk(ast, false, fn
          {^name, _, args} = node, _found when is_list(args) -> {node, length(args) == arity}
          node, found -> {node, found}
        end)

      found
    end

    defp function_definition?({kind, _, [head, _body]}, name, arity) when kind in [:def, :defp],
      do: function_head?(head, name, arity)

    defp function_definition?(_statement, _name, _arity), do: false

    defp function_head?({name, _, args}, name, arity) when is_list(args),
      do: length(args) == arity

    defp function_head?({name, _, nil}, name, 0), do: true

    defp function_head?({:when, _, [head, _guard]}, name, arity),
      do: function_head?(head, name, arity)

    defp function_head?(_head, _name, _arity), do: false
  end
end
