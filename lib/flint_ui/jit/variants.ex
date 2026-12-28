defmodule FlintUI.JIT.Variants do
  @moduledoc false

  alias FlintUI.JIT.CSS

  @breakpoints FlintUI.Utilities.breakpoints()
               |> Enum.with_index(1)
               |> Map.new(fn {{name, width}, rank} -> {name, {rank, width}} end)

  @breakpoint_names Map.new(@breakpoints, fn {name, {rank, _width}} -> {rank, name} end)

  @state_ranks %{
    "motion-reduce" => 1,
    "hover" => 2,
    "focus-visible" => 3,
    "disabled" => 4,
    "aria-expanded" => 5,
    "rtl" => 6,
    "ltr" => 7,
    "dark" => 8,
    "light" => 9,
    "phx-click-loading" => 10,
    "phx-submit-loading" => 11,
    "phx-change-loading" => 12
  }

  def parse(token) do
    parts = String.split(token, ":")
    {base, variants} = List.pop_at(parts, -1)

    with true <- is_binary(base) and base != "",
         {:ok, base, important} <- split_important(base),
         {:ok, breakpoint, states} <- classify(variants) do
      states = Enum.sort_by(states, &state_rank/1)
      breakpoint_name = breakpoint_name(breakpoint)
      token_base = if important, do: base <> "!", else: base

      canonical =
        (List.wrap(breakpoint_name) ++ states ++ [token_base])
        |> Enum.join(":")

      {:ok,
       %{
         base: base,
         important: important,
         breakpoint: breakpoint,
         breakpoint_name: breakpoint_name,
         states: states,
         canonical: canonical,
         rank: {breakpoint_rank(breakpoint), Enum.map(states, &state_rank/1)}
       }}
    else
      false -> :error
      :error -> :error
    end
  end

  # A trailing `!` marks the utility important (Tailwind v4 syntax). It is a
  # token-level modifier: the base resolves without it, and only the JIT
  # emits the important rule — the static sheet never contains one.
  defp split_important(base) do
    case String.split(base, "!", parts: 2) do
      [stripped, ""] when stripped != "" -> {:ok, stripped, true}
      [^base] -> {:ok, base, false}
      _ -> :error
    end
  end

  def base(token) do
    case List.pop_at(String.split(token, ":"), -1) do
      {base, _variants} -> String.trim_trailing(base, "!")
      _ -> token
    end
  end

  def apply(rule, parsed) do
    token = parsed.canonical

    cond do
      parsed.breakpoint == nil and parsed.states == [] and not parsed.important ->
        [put_order(rule, parsed.rank, token)]

      not contains_class?(rule.selector, parsed.base) ->
        [put_order(rule, {0, []}, rule.selector)]

      Enum.any?(parsed.states, &(&1 in ["dark", "light"])) ->
        apply_scheme(rule, parsed)

      parsed.states == [] ->
        selector = rename_selector(rule.selector, parsed)
        media = combine_media(rule[:media], breakpoint_media(parsed.breakpoint))

        [
          rule
          |> Map.merge(%{
            selector: selector,
            media: media,
            order: order(rule, parsed.rank, token)
          })
          |> mark_important(parsed)
        ]

      true ->
        selector =
          rule.selector
          |> split_selectors()
          |> Enum.filter(&contains_class?(&1, parsed.base))
          |> Enum.filter(&simple_selector?/1)
          |> Enum.flat_map(&compose_states(&1, parsed.states))
          |> Enum.map(&rename_class(&1, parsed.base, token))
          |> Enum.join(", ")

        if selector == "" do
          []
        else
          media =
            [rule[:media], breakpoint_media(parsed.breakpoint), state_media(parsed.states)]
            |> Enum.reject(&is_nil/1)
            |> Enum.reduce(nil, &combine_media/2)

          [
            rule
            |> Map.merge(%{
              selector: selector,
              media: media,
              order: order(rule, parsed.rank, token)
            })
            |> mark_important(parsed)
          ]
        end
    end
  end

  # Important tokens narrow grouped selectors to the marked class, so the
  # `!important` declarations never leak onto sibling classes sharing a rule.
  defp rename_selector(selector, parsed) do
    if parsed.important do
      selector
      |> split_selectors()
      |> Enum.filter(&contains_class?(&1, parsed.base))
      |> Enum.map(&rename_class(&1, parsed.base, parsed.canonical))
      |> Enum.join(", ")
    else
      rename_class(selector, parsed.base, parsed.canonical)
    end
  end

  defp mark_important(rule, %{important: true}) do
    Map.update!(rule, :declarations, fn declarations ->
      Enum.map(declarations, fn {property, value} -> {property, value <> " !important"} end)
    end)
  end

  defp mark_important(rule, _parsed), do: rule

  # Scheme variants (dark:/light:) are standalone — they do not compose with
  # breakpoints or other states. Each emits two rules: one targeting the
  # explicit data-color-scheme attribute, and one for the system preference
  # guarded against an explicit opposite scheme on :root.
  defp apply_scheme(rule, parsed) do
    token = parsed.canonical
    scheme = if "dark" in parsed.states, do: "dark", else: "light"
    other = if scheme == "dark", do: "light", else: "dark"

    renamed = rename_selector(rule.selector, parsed)

    explicit =
      [renamed]
      |> dual(~s([data-color-scheme="#{scheme}"]))
      |> Enum.join(", ")

    system = ":root:not([data-color-scheme=\"#{other}\"]) #{renamed}"

    [
      rule
      |> Map.merge(%{
        selector: explicit,
        media: nil,
        order: order(rule, parsed.rank, token)
      })
      |> mark_important(parsed),
      rule
      |> Map.merge(%{
        selector: system,
        media: "(prefers-color-scheme: #{scheme})",
        order: order(rule, parsed.rank, token)
      })
      |> mark_important(parsed)
    ]
  end

  defp put_order(rule, rank, tie), do: Map.put(rule, :order, order(rule, rank, tie))

  defp order(rule, rank, tie) do
    {rank, Map.get(rule, :source_order, {0, 0}), tie}
  end

  def simple_selector?(selector) do
    String.starts_with?(selector, ".") and
      not String.contains?(selector, [",", " ", ">", "+", "~", "(", ")"])
  end

  defp classify(variants) do
    {breakpoints, states} = Enum.split_with(variants, &Map.has_key?(@breakpoints, &1))

    with true <- length(breakpoints) <= 1,
         true <- Enum.all?(states, &state?/1) do
      {:ok, breakpoint_config(List.first(breakpoints)), states}
    else
      _ -> :error
    end
  end

  defp state?("aria-expanded"), do: true
  defp state?("data-" <> rest), do: Regex.match?(~r/^[a-z0-9-]+(=[a-z0-9_-]+)?$/, rest)
  defp state?(variant), do: Map.has_key?(@state_ranks, variant)

  defp state_rank("data-" <> _ = variant), do: {8, variant}
  defp state_rank(variant), do: {@state_ranks[variant], variant}

  defp breakpoint_config(nil), do: nil
  defp breakpoint_config(name), do: Map.fetch!(@breakpoints, name)
  defp breakpoint_name(nil), do: nil
  defp breakpoint_name({rank, _width}), do: Map.fetch!(@breakpoint_names, rank)
  defp breakpoint_rank(nil), do: 0
  defp breakpoint_rank({rank, _width}), do: rank
  defp breakpoint_media(nil), do: nil
  defp breakpoint_media({_rank, width}), do: "(min-width: #{width})"

  defp state_media(states) do
    if "motion-reduce" in states, do: "(prefers-reduced-motion: reduce)", else: nil
  end

  defp rename_class(selector, base, token) do
    Regex.replace(
      ~r/\.#{Regex.escape(CSS.escape(base))}(?![a-zA-Z0-9_-])/,
      selector,
      fn _ -> "." <> CSS.escape(token) end
    )
  end

  defp contains_class?(selector, base) do
    Regex.match?(~r/\.#{Regex.escape(CSS.escape(base))}(?![a-zA-Z0-9_-])/, selector)
  end

  defp compose_states(selector, states) do
    Enum.reduce(states, [selector], fn state, selectors ->
      cond do
        state == "hover" -> Enum.map(selectors, &(&1 <> ":hover"))
        state == "focus-visible" -> Enum.map(selectors, &(&1 <> ":focus-visible"))
        state == "disabled" -> Enum.map(selectors, &(&1 <> ":disabled"))
        state == "aria-expanded" -> Enum.map(selectors, &(&1 <> ~s([aria-expanded="true"])))
        state == "rtl" -> dual(selectors, ~s([dir="rtl"]))
        state == "ltr" -> dual(selectors, ~s([dir="ltr"]))
        String.starts_with?(state, "data-") -> dual(selectors, attribute_selector(state))
        String.starts_with?(state, "phx-") -> phx_loading(selectors, state)
        true -> selectors
      end
    end)
  end

  # LiveView loading classes are applied both on the element itself and on
  # ancestors, so each variant emits both `.phx-*-loading&` and `.phx-*-loading &`.
  defp phx_loading(selectors, state) do
    Enum.flat_map(selectors, fn selector ->
      ["." <> state <> selector, "." <> state <> " " <> selector]
    end)
  end

  defp dual(selectors, attribute) do
    Enum.flat_map(selectors, fn selector ->
      [selector <> attribute, attribute <> " " <> selector]
    end)
  end

  defp attribute_selector(variant) do
    case String.split(variant, "=", parts: 2) do
      [name, value] -> "[#{name}=\"#{value}\"]"
      [name] -> "[#{name}]"
    end
  end

  defp combine_media(nil, media), do: media
  defp combine_media(media, nil), do: media
  defp combine_media(media, other), do: "#{media} and #{other}"

  defp split_selectors(selector), do: split_selectors(selector, [], [], 0)

  defp split_selectors("", current, acc, _depth) do
    [current |> IO.iodata_to_binary() |> String.trim() | acc]
    |> Enum.reverse()
  end

  defp split_selectors(<<char::utf8, rest::binary>>, current, acc, depth) do
    cond do
      char == ?( ->
        split_selectors(rest, [current, "("], acc, depth + 1)

      char == ?) ->
        split_selectors(rest, [current, ")"], acc, max(depth - 1, 0))

      char == ?, and depth == 0 ->
        split_selectors(rest, [], [current |> IO.iodata_to_binary() |> String.trim() | acc], 0)

      true ->
        split_selectors(rest, [current, <<char::utf8>>], acc, depth)
    end
  end
end
