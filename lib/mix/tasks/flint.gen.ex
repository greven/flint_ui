defmodule Mix.Tasks.Flint.Gen do
  use Mix.Task

  @shortdoc "Generates a new component scaffold"

  @moduledoc """
  Generates the scaffold for a new FlintUI component.

      mix flint.gen rating
      mix flint.gen rating --hook
      mix flint.gen rating --force

  The name is the snake_case component name. The task creates every touchpoint
  a component has and patches the registries, so the result compiles
  immediately and the existing compile-time checks (`@flint_schema` validation,
  `schema_attrs` consistency) verify the scaffold:

    * `lib/flint_ui/base/<name>.ex` — the headless base module (`@flint_schema`,
      `build_attrs/1`, `schema_attrs`, `render/1`)
    * `lib/flint_ui/base.ex` — the `@components` entry
    * `lib/flint_ui/registry/<name>.ex` — the styled registry entry
    * `lib/flint_ui/registry.ex` — the `@modules` entry
    * `priv/templates/styled/<name>.ex.eex` — the styled wrapper template
    * `priv/templates/styled/<name>.css` — the theme stylesheet part
    * `test/base/<name>_test.exs` — the base test with the PartsContract tests
    * `test/styled/<name>_test.exs` — the styled wrapper test

  Every file carries TODO markers where the component's own decisions go.
  Triple-quote delimiters inside the templates are written as __DQUOTE__ and
  __SQUOTE__ tokens so the heredocs below cannot terminate early.

  Options:

    * `--hook` — also generate a JS hook stub in `assets/src/components` and
      register it in `assets/src/hooks.ts`.
    * `--force` — overwrite existing files.
    * `--no-compile` — skip the verification compile.
  """

  @switches [hook: :boolean, force: :boolean, compile: :boolean]
  @aliases [f: :force]

  @impl Mix.Task
  def run(args) do
    {opts, argv, invalid} = OptionParser.parse(args, strict: @switches, aliases: @aliases)

    if invalid != [] do
      Mix.raise("Unknown option(s): #{Enum.map_join(invalid, ", ", &elem(&1, 0))}")
    end

    name =
      case argv do
        [name] -> name
        _ -> Mix.raise("expected exactly one component name, for example: mix flint.gen rating")
      end

    unless Regex.match?(~r/^[a-z][a-z0-9_]*$/, name) do
      Mix.raise(
        "invalid component name #{inspect(name)}: use snake_case, for example: mix flint.gen rating"
      )
    end

    camel = Macro.camelize(name)
    version = Mix.Project.config()[:version] || "0.1.0"
    hook? = Keyword.get(opts, :hook, false)
    force? = Keyword.get(opts, :force, false)

    files =
      [
        {"lib/flint_ui/base/#{name}.ex", base_module(name, camel, version)},
        {"lib/flint_ui/registry/#{name}.ex", registry_entry(name, camel)},
        {"priv/templates/styled/#{name}.ex.eex", styled_template(name, camel)},
        {"priv/templates/styled/#{name}.css", styled_css(name)},
        {"test/base/#{name}_test.exs", base_test(name, camel)},
        {"test/styled/#{name}_test.exs", styled_test(name, camel)}
      ] ++
        if hook? do
          [
            {"assets/src/components/#{name}.ts", hook_stub(camel)},
            {"assets/src/components/#{name}.test.ts", hook_test_stub(name, camel)}
          ]
        else
          []
        end

    existing = Enum.filter(files, fn {path, _} -> File.exists?(path) end)

    if existing != [] and not force? do
      Mix.raise(
        "refusing to overwrite existing file(s): #{Enum.map_join(existing, ", ", &elem(&1, 0))}\n" <>
          "pass --force to overwrite"
      )
    end

    Enum.each(files, fn {path, content} ->
      File.mkdir_p!(Path.dirname(path))
      File.write!(path, content)
      Mix.shell().info([:green, "* creating ", :reset, path])
    end)

    patches =
      [
        {"lib/flint_ui/base.ex", &patch_base_components(&1, name)},
        {"lib/flint_ui/registry.ex", &patch_registry_modules(&1, camel)}
      ] ++
        if hook?, do: [{"assets/src/hooks.ts", &patch_hooks(&1, name, camel)}], else: []

    Enum.each(patches, fn {path, patch} ->
      content = File.read!(path)

      case patch.(content) do
        {:ok, patched} ->
          File.write!(path, patched)
          Mix.shell().info([:green, "* patching ", :reset, path])

        :already ->
          Mix.shell().info([:yellow, "* already registered in ", :reset, path])
      end
    end)

    formattable =
      for {path, _} <- files ++ patches, Path.extname(path) in [".ex", ".exs"], do: path

    Mix.Task.reenable("format")
    Mix.Task.run("format", formattable)

    if Keyword.get(opts, :compile, true) do
      Mix.Task.run("app.config")
      # The invocation already compiled the project to load this task, so
      # reenable the task or the verification compile would be a no-op.
      Mix.Task.reenable("compile")

      case Mix.Task.run("compile", ["--warnings-as-errors"]) do
        {:error, _diagnostics} ->
          Mix.shell().error("* compile failed — fix the errors above before continuing")

        {:ok, diagnostics} when diagnostics != [] ->
          Mix.shell().error("* compile produced diagnostics — fix them before continuing")

        _other ->
          Mix.shell().info([:green, "* compiles clean with --warnings-as-errors"])
      end
    end

    hook_step =
      if hook?,
        do: "      6. Implement the client behavior in assets/src/components/#{name}.ts.",
        else: ""

    Mix.shell().info("""

    Scaffold for #{name} is in place. Next steps:

      1. Fill the TODO markers, starting with lib/flint_ui/base/#{name}.ex
         (moduledoc, parts, states, attributes, render markup).
      2. Declare the styled props in lib/flint_ui/registry/#{name}.ex and map
         them onto data-* hooks in priv/templates/styled/#{name}.ex.eex.
      3. Style the anatomy in priv/templates/styled/#{name}.css (@layer
         components, selectors for every non-default prop).
      4. Extend the scenario matrix in test/base/#{name}_test.exs — one scenario
         per state, keeping the PartsContract tests green.
      5. If the component is a bordered interactive control, add its focused
         root to priv/templates/focus.css. If it emits events, list them in the
         @components entry in lib/flint_ui/base.ex.
    #{hook_step}
    """)
  end

  # Templates. __DQUOTE__ and __SQUOTE__ become triple-quote delimiters after
  # the heredoc is read; __NAME__ and __CAMEL__ become the component names.

  defp base_module(name, camel, version) do
    ~S"""
    defmodule FlintUI.Base.__CAMEL__ do
      @moduledoc __DQUOTE__
      TODO: describe what the component renders and when to use it, in one
      sentence first (the docs catalog reads the first paragraph).

      ## Accessibility

      TODO: document the accessibility contract.

      ## Keyboard

      TODO: document the keyboard behavior, or state that there is none.
      __DQUOTE__

      use FlintUI.Component

      @flint_schema [
        parts: [
          root: [
            %{name: "[data-element]", value: "__NAME__", doc: "Identifies the component type."},
            %{name: "[data-part]", value: "root", doc: "Identifies the root element."}
            # TODO: declare every attribute each part element carries, in DOM
            # order, root first. Data attributes are written as selectors
            # ("[data-disabled]"), plain attributes (aria-busy, role) without
            # brackets. Add further parts after :root as the markup needs them.
          ]
        ]
        # TODO: declare states as {"name", attr: "[data-x]", doc: "..."} tuples;
        # their selectors derive from the root's data-element and the declared
        # attribute, so a state cannot drift from the parts declaration:
        # states: [
        #   {"disabled", attr: "[data-disabled]", doc: "The component is disabled."}
        # ]
      ]

      @impl true
      def meta do
        %Meta{
          name: :__NAME__,
          # TODO: pick the canonical type from FlintUI.Meta.types/0.
          type: :element,
          # TODO: bump to the release that ships the component.
          since: "__VERSION__",
          status: :draft
        }
      end

      @impl true
      def build_attrs(_assigns) do
        %{
          root: %{
            "data-element" => "__NAME__",
            "data-part" => "root"
          }
        }
      end

      @doc false

      schema_attrs(:render,
        attrs: [
          %{name: :rest, type: :global, doc: "Additional HTML attributes."}
          # TODO: declare the public attributes here.
        ],
        slots: [
          %{
            name: :inner_block,
            required: true,
            doc: "TODO: the content of the component."
          }
        ]
      )

      @impl true
      def render(assigns) do
        ~H__DQUOTE__
        <%!-- TODO: change the root element to match the component's semantics. --%>
        <div {@rest} {@flint_parts[:root]}>{render_slot(@inner_block)}</div>
        __DQUOTE__
      end
    end
    """
    |> expand_tokens(name, camel)
    |> String.replace("__VERSION__", version)
  end

  defp registry_entry(name, camel) do
    ~S"""
    defmodule FlintUI.Registry.__CAMEL__ do
      @moduledoc false

      # TODO: add the aliases the entry needs as you fill it in (Prop for
      # props, Var for vars, Attr for content attributes, Slot for slots).
      alias FlintUI.Registry.Entry

      def entry do
        %Entry{
          name: :__NAME__,
          base: FlintUI.Base.__CAMEL__,
          target: "lib/my_app_web/components.ex",
          install: "mix flint.add __NAME__",
          css: "styled/__NAME__.css",
          # TODO: pick the token namespaces the theme part consumes.
          tokens: [:color, :radius, :font, :shadow, :control],
          slots: [],
          props: [
            # TODO: declare the presentational props the styled wrapper maps
            # onto data-* hooks, for example:
            # Prop.new(
            #   name: :size,
            #   values: ["xs", "sm", "md", "lg", "xl"],
            #   default: "md",
            #   doc: "The component size."
            # )
          ],
          vars: []
        }
      end
    end
    """
    |> expand_tokens(name, camel)
  end

  defp styled_template(name, camel) do
    ~S"""
    @doc __DQUOTE__
    TODO: describe the styled component and its presentational props.

    Part of `FlintUI.Styled` — import with `use FlintUI`. Theming lives in the packaged theme stylesheet; this wrapper
    maps its presentational attributes onto the `data-*` hooks the theme targets. Headless behavior comes from `FlintUI.Base.__CAMEL__`.
    __DQUOTE__
    <%= @attrs %>
    <%= @slots %>

    def <%= @name %>(assigns) do
      ~H__DQUOTE__
      <FlintUI.Base.__NAME__
        data-__NAME__
        class={@class}
        {@rest}
      >
        {render_slot(@inner_block)}
      </FlintUI.Base.__NAME__>
      __DQUOTE__
    end
    """
    |> expand_tokens(name, camel)
  end

  defp styled_css(name) do
    ~S"""
    @layer components {
        /* TODO: style the component anatomy here. Target the base component's
           data-element and data-part hooks and map every non-default prop onto
           a selector. Never define --fl-__NAME__-radius and stay under 5
           --fl-__NAME__-* variables. */
        [data-element="__NAME__"] {
            box-sizing: border-box;
        }
    }
    """
    |> String.replace("__NAME__", name)
  end

  defp base_test(name, camel) do
    ~S"""
    defmodule FlintUI.Base.__CAMEL__Test do
      use ExUnit.Case, async: true

      import Phoenix.LiveViewTest, only: [render_component: 2]

      alias FlintUI.{PartsContract, TestDOM}

      defmodule TestComponent do
        use Phoenix.Component
        use FlintUI.Base

        def default(assigns) do
          ~H__DQUOTE__
          <.__NAME__>Content</.__NAME__>
          __DQUOTE__
        end
      end

      defp render(fun) do
        render_component(fun, %{}) |> TestDOM.parse()
      end

      test "renders the root element" do
        document = render(&TestComponent.default/1)

        assert TestDOM.count(document, ~s([data-element="__NAME__"])) == 1
        assert TestDOM.attr(document, ~s([data-element="__NAME__"]), "data-part") == "root"
      end

      test "every rendered part attribute is declared in the schema" do
        scenarios = [
          {&TestComponent.default/1, []}
          # TODO: add one scenario per state and branch, each with the caller
          # attributes its ignore: list needs.
        ]

        for {fun, ignore} <- scenarios do
          document = render(fun)
          PartsContract.assert_emitted_declared(FlintUI.Base.__CAMEL__, document, ignore: ignore)
        end
      end

      # TODO: assert each declared state selector against its scenario:
      # test "declared state selectors match the rendered DOM" do
      #   document = render(&TestComponent.default/1)
      #   PartsContract.assert_state(FlintUI.Base.__CAMEL__, document, "state-name", false)
      # end
    end
    """
    |> expand_tokens(name, camel)
  end

  defp styled_test(name, camel) do
    ~S"""
    defmodule FlintUI.Styled.__CAMEL__Test do
      use FlintUI.StyledCase, async: true

      setup_all do
        wrapper =
          compile_wrapper!(:__NAME__, ~S__SQUOTE__
          def defaults(assigns) do
            ~H__DQUOTE__
            <.__NAME__>Content</.__NAME__>
            __DQUOTE__
          end
          __SQUOTE__)

        %{wrapper: wrapper}
      end

      test "renders the base component", %{wrapper: wrapper} do
        document = render(wrapper, :defaults)

        assert LazyHTML.tag(root(document, :__NAME__)) == ["div"]
        assert attr(document, :__NAME__, "data-part") == ["root"]
        # TODO: assert the wrapper maps its props onto data-* hooks.
      end
    end
    """
    |> expand_tokens(name, camel)
  end

  defp hook_stub(camel) do
    ~S"""
    import { FlintHook } from "../lib/core";

    /** TODO: describe the client behavior this hook adds. */
    export class __CAMEL__ extends FlintHook {
      mounted(): void {
        super.mounted();
        // TODO: implement the client behavior.
      }
    }
    """
    |> String.replace("__CAMEL__", camel)
  end

  defp hook_test_stub(name, camel) do
    ~S"""
    import { describe, expect, it } from "vitest";
    import { __CAMEL__ } from "./__NAME__";

    describe("__CAMEL__", () => {
      it("TODO: test the client behavior", () => {
        // TODO: write the hook tests.
        expect(typeof __CAMEL__).toBe("function");
      });
    });
    """
    |> String.replace("__CAMEL__", camel)
    |> String.replace("__NAME__", name)
  end

  defp expand_tokens(template, name, camel) do
    template
    |> String.replace("__DQUOTE__", "\"\"\"")
    |> String.replace("__SQUOTE__", "'''")
    |> String.replace("__CAMEL__", camel)
    |> String.replace("__NAME__", name)
  end

  # Registry patches

  defp patch_base_components(content, name) do
    if String.contains?(content, "{:#{name},") do
      :already
    else
      patch_region(
        content,
        ~r/(  @components \[\n)(.*?)(\n  \])/s,
        ~r/^\s*\{:([a-z0-9_]+),/,
        "    {:#{name}, []},",
        name,
        comma: true
      )
    end
  end

  defp patch_registry_modules(content, camel) do
    if String.contains?(content, "FlintUI.Registry.#{camel},") do
      :already
    else
      patch_region(
        content,
        ~r/(  @modules \[\n)(.*?)(\n  \])/s,
        ~r/^\s*FlintUI\.Registry\.([A-Za-z0-9]+),?\s*$/,
        "    FlintUI.Registry.#{camel},",
        camel,
        comma: true
      )
    end
  end

  defp patch_hooks(content, name, camel) do
    if String.contains?(content, ~s/"FlintUI.#{camel}":/) do
      :already
    else
      with {:ok, content} <-
             patch_region(
               content,
               ~r/\A((?:import [^\n]*\n)+)/,
               ~r/^import \{ \w+ \} from "\.\/components\/([a-z0-9_]+)";/,
               ~s/import { #{camel} } from ".\/components\/#{name}";/,
               name,
               comma: false
             ),
           {:ok, content} <-
             patch_region(
               content,
               ~r/(export const hooks = \{\n)(.*?)(\n\};)/s,
               ~r/^\s*"FlintUI\.([A-Za-z0-9]+)":/,
               ~s/  "FlintUI.#{camel}": #{camel},/,
               camel,
               comma: true
             ) do
        {:ok, content}
      end
    end
  end

  # Inserts `new_line` into the region matched by `region_regex`, keeping the
  # region's lines sorted by the key captured by `line_regex`. With
  # `comma: true` the entry lines are comma-normalized afterwards: every entry
  # but the last keeps a trailing comma, the last one drops it.
  defp patch_region(content, region_regex, line_regex, new_line, new_key, opts) do
    case Regex.run(region_regex, content) do
      nil ->
        Mix.raise(
          "could not find the registry region (expected a match for #{inspect(region_regex)})"
        )

      captures ->
        {pre, inner, post} = region_parts(captures)

        patched =
          insert_sorted(inner, line_regex, new_line, new_key, Keyword.get(opts, :comma, false))

        {:ok,
         String.replace(content, pre <> inner <> post, pre <> patched <> post, global: false)}
    end
  end

  defp region_parts([_, pre, inner, post]), do: {pre, inner, post}
  defp region_parts([_, inner]), do: {"", inner, ""}

  defp insert_sorted(inner, line_regex, new_line, new_key, comma?) do
    lines = String.split(inner, "\n", trim: false)
    matches = matching_indices(lines, line_regex)

    if matches == [] do
      Mix.raise("could not find the insertion point (no line matches #{inspect(line_regex)})")
    end

    insert_at =
      Enum.find_value(matches, fn idx ->
        [_, key] = Regex.run(line_regex, Enum.at(lines, idx))
        if key > new_key, do: idx
      end)

    idx = insert_at || List.last(matches) + 1
    lines = List.insert_at(lines, idx, new_line)

    if comma? do
      normalize_commas(lines, matching_indices(lines, line_regex))
    else
      Enum.join(lines, "\n")
    end
  end

  defp matching_indices(lines, line_regex) do
    lines
    |> Enum.with_index()
    |> Enum.filter(fn {line, _idx} -> Regex.match?(line_regex, line) end)
    |> Enum.map(&elem(&1, 1))
  end

  defp normalize_commas(lines, entry_indices) do
    last = List.last(entry_indices)

    lines
    |> Enum.with_index()
    |> Enum.map(fn {line, idx} ->
      cond do
        idx not in entry_indices ->
          line

        idx == last ->
          String.trim_trailing(line, ",")

        String.ends_with?(line, ",") ->
          line

        true ->
          line <> ","
      end
    end)
    |> Enum.join("\n")
  end
end
