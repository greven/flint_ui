defmodule FlintUI.JIT.Serializer do
  @moduledoc false

  alias FlintUI.JIT.CSS

  @layer_rank %{base: 0, components: 1, utilities: 2, focus: 3}

  def stylesheet(rules) do
    rules =
      rules
      |> Enum.uniq_by(&{&1.layer, &1.selector, &1[:media], &1.declarations})
      |> Enum.sort_by(&sort_key/1)

    components =
      rules |> Enum.filter(&(&1.layer == :components)) |> Enum.map_join("\n", &rule_css/1)

    utilities =
      rules |> Enum.filter(&(&1.layer == :utilities)) |> Enum.map_join("\n", &rule_css/1)

    """
    /* FlintUI JIT stylesheet. Generated from your sources; edit
     * `FlintUI.Utilities` or your plugin instead of this output.
     *
     * Classes are prefixed `fl-` and read the `--fl-*` tokens. The `focus`
     * layer stays last so focus treatments win.
     */
    @layer base, components, utilities, focus;

    #{layer_block(:components, components)}

    #{layer_block(:utilities, utilities)}
    """
    |> String.trim_trailing()
    |> Kernel.<>("\n")
  end

  def rule_css(%{selector: selector, declarations: declarations} = rule) do
    body = "  #{selector} { #{CSS.declarations_to_css(declarations)} }"

    case rule[:media] do
      nil -> body
      media -> "  @media #{media} {\n  #{body}\n  }"
    end
  end

  defp layer_block(_layer, ""), do: ""
  defp layer_block(layer, body), do: "@layer #{layer} {\n#{body}\n}"

  defp sort_key(rule) do
    {
      Map.get(@layer_rank, rule.layer, 2),
      Map.get(rule, :plugin, 0),
      Map.get(rule, :order, {0, [], ""}),
      Map.get(rule, :source_order, {0, 0}),
      rule.selector
    }
  end
end
