defmodule FlintUI.CSSBlocks do
  @moduledoc """
  Renders the repetitive CSS block families declared in the registry.

  Each `FlintUI.Registry.Block` instantiates its rule templates once per prop
  value. The result is spliced into the owner's stylesheet at its
  `flint:blocks` marker when `FlintUI.Generator.theme_source/0` assembles the
  theme, so generated rules keep the exact cascade position of the
  hand-written rules they replace.

  Rule templates use `{value}` for the current prop value and `{marker}` for
  the owner's marker attribute (such as `data-control`). Selectors may be
  strings or lists of segments; list segments are trimmed and joined with one
  space before placeholder expansion. `{value+N}` and
  `{value-N}` expand to the numeric value offset by N, for scales whose
  multipliers step with the value. Selectors may also use `{values_from}` for
  the cumulative attribute list of the remaining values, and a rule with
  `cumulative: true` repeats its whole selector once per remaining value. A
  block's `media` map wraps each value's rules in that value's `@media`
  condition, and `reverse` renders the value groups largest-first.
  Rule-level `overrides` refine the block's overrides for a single rule.

  A stylesheet with one repetitive region carries a single `/* flint:blocks */`
  marker, which renders every unlabeled block. A stylesheet with several
  regions names each marker — `/* flint:blocks calendar */` — and renders the
  blocks declared with the matching `label`. Splicing validates the
  correspondence: every marker must render at least one block, every block
  must be rendered by exactly one marker, and no two markers may share a name.
  """

  alias FlintUI.Registry.Block

  @marker "flint:blocks"
  @marker_line ~r/^[ \t]*\/\* #{@marker}(?: ([a-z_]+))? \*\/[ \t]*$/m

  @doc "The marker comment that names the splice point inside a stylesheet."
  def marker, do: "/* #{@marker} */"

  @doc "Whether the stylesheet source contains a splice marker."
  def marked?(source), do: Regex.match?(@marker_line, source)

  @doc "Replaces every marker line in `source` with the rendered blocks of `owner`."
  def splice(source, owner) do
    validate!(source, owner)

    Regex.replace(@marker_line, source, fn _full, label ->
      render(owner, label)
    end)
  end

  @doc """
  Renders the block families of a primitive or entry into CSS.

  The unnamed marker (`""`) renders every unlabeled block; a named marker
  renders the blocks whose `label` matches.
  """
  def render(owner, label \\ "")

  def render(%{blocks: blocks, marker: marker}, label) do
    blocks
    |> Enum.filter(fn %Block{label: block_label} -> (block_label || "") == label end)
    |> Enum.map(&render_block(&1, marker))
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n")
  end

  def render_block(%Block{} = block, marker) do
    values = if block.reverse, do: Enum.reverse(block.values), else: block.values

    values
    |> Enum.map(fn value -> render_value(block, marker, value) end)
    |> Enum.join("\n\n")
  end

  defp render_value(block, marker, value) do
    index = Enum.find_index(block.values, &(&1 == value)) || 0
    condition = Map.get(block.media, value)
    pad = String.duplicate(" ", if(condition, do: 8, else: 4))

    css =
      block.rules
      |> Enum.map(fn rule -> render_rule(rule, block, marker, value, index, pad) end)
      |> Enum.join("\n\n")

    if condition do
      "    @media (#{condition}) {\n#{css}\n    }"
    else
      css
    end
  end

  defp render_rule(rule, block, marker, value, index, pad) do
    template =
      rule.selector
      |> selector_template()
      |> String.replace("{marker}", marker)

    selector =
      if rule[:cumulative] do
        block.values
        |> Enum.drop(index)
        |> Enum.map(&expand_value(template, &1))
        |> Enum.join(",\n" <> pad)
      else
        template
        |> expand_value(value)
        |> String.replace("{values_from}", values_from(block, index))
      end

    declarations =
      rule.declarations
      |> Enum.map(fn {name, template} ->
        {name,
         template
         |> expand_value(value)
         |> String.replace("{values_from}", values_from(block, index))}
      end)
      |> apply_overrides(Map.get(block.overrides, value, []))
      |> apply_overrides(Map.get(rule[:overrides] || %{}, value, []))

    body =
      declarations
      |> Enum.map(fn {name, val} -> "#{pad}    #{name}: #{val};" end)
      |> Enum.join("\n")

    "#{pad}#{selector} {\n#{body}\n#{pad}}"
  end

  defp selector_template(selector) when is_binary(selector), do: selector

  defp selector_template(selector) when is_list(selector) do
    selector
    |> Enum.map(&String.trim/1)
    |> Enum.join(" ")
  end

  # The attribute selectors of every value from `index` to the end of the
  # scale, for selectors that target a cumulative range of values.
  defp values_from(block, index) do
    block.values
    |> Enum.drop(index)
    |> Enum.map(fn value -> ~s([data-#{block.prop}="#{value}"]) end)
    |> Enum.join(", ")
  end

  @value_placeholder ~r/\{value([+-]\d+)?\}/

  # Expands {value}, {value+N}, and {value-N}. The arithmetic forms need a
  # numeric value and raise otherwise, so a mistyped scale fails at compile
  # time rather than rendering a broken multiplier.
  defp expand_value(template, value) do
    Regex.replace(@value_placeholder, template, fn _, offset ->
      case offset do
        "" ->
          value

        offset ->
          case Integer.parse(value) do
            {int, ""} ->
              Integer.to_string(int + String.to_integer(offset))

            _ ->
              raise ArgumentError,
                    "arithmetic placeholder {value#{offset}} needs a numeric value, got: #{inspect(value)}"
          end
      end
    end)
  end

  # Overrides replace the declaration with the same property name in the rules
  # that declare it; a nil value omits the declaration for that value, and rules
  # without the property are left unchanged.
  defp apply_overrides(declarations, []), do: declarations

  defp apply_overrides(declarations, overrides) do
    Enum.reduce(overrides, declarations, fn
      {name, nil}, acc ->
        List.keydelete(acc, name, 0)

      {name, val}, acc ->
        case List.keyfind(acc, name, 0) do
          nil -> acc
          _ -> List.keyreplace(acc, name, 0, {name, val})
        end
    end)
  end

  # Every marker must render at least one block, every block must be rendered
  # by exactly one marker, and no two markers may share a label — a mismatch
  # would silently drop rules or duplicate them in the assembled theme.
  defp validate!(source, owner) do
    where = owner[:path] || "stylesheet"

    marker_labels =
      @marker_line
      |> Regex.scan(source)
      |> Enum.map(fn
        [_full] -> ""
        [_full, label] -> label
      end)

    block_labels = Enum.map(owner.blocks, fn %Block{label: label} -> label || "" end)

    orphan_markers = marker_labels |> Enum.reject(&(&1 in block_labels)) |> Enum.uniq()
    orphan_blocks = block_labels |> Enum.reject(&(&1 in marker_labels)) |> Enum.uniq()

    cond do
      marker_labels |> Enum.frequencies() |> Enum.any?(fn {_label, n} -> n > 1 end) ->
        raise ArgumentError, "duplicate flint:blocks markers in #{where}"

      orphan_markers != [] ->
        raise ArgumentError,
              "flint:blocks marker(s) [#{Enum.join(orphan_markers, ", ")}] match no block in #{where}"

      orphan_blocks != [] ->
        raise ArgumentError,
              "block label(s) [#{Enum.join(orphan_blocks, ", ")}] match no flint:blocks marker in #{where}"

      true ->
        :ok
    end
  end
end
