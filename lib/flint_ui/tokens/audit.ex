defmodule FlintUI.Tokens.Audit do
  @moduledoc """
  Audits an application's token usage, theme overrides, and hardcoded values.

  `mix flint.tokens.audit` reads the installed theme plus the app's CSS and
  source files, then reports:

    * references to `--fl-*` tokens that nothing defines;
    * `[data-theme]` blocks that override an unknown token, retune a palette
      hue, or set `color-scheme`;
    * `[data-palette]` blocks that set `color-scheme`, and how much of the hue
      set a custom palette covers;
    * `extra_hues` entries missing their core token or tone hooks;
    * an installed theme that no longer matches the library default;
    * raw colors and lengths in app CSS where a token belongs;
    * app tokens nothing references (`--unused`);
    * palette labels below AA (`--contrast`).

  The analyzer is text-only: it parses CSS declarations, never the cascade, and
  it does not parse HEEx markup. `audit/3` takes in-memory sources so it can be
  tested without a project; `run/1` reads from disk.
  """

  alias FlintUI.{Generator, Palette, Theme}
  alias FlintUI.Palette.{Color, Tone}

  @roles ~w(primary neutral info success warning danger)
  @derived ~w(on text soft soft-border)
  @extensions ~w(css ex exs heex eex leex)
  @skip ~w(deps/ _build/ node_modules/ priv/static/)
  @generated ~w(flint.css flint-utilities.css flint-jit.css flint-flags.css flint-icons.css flint-elements.css)
  @hues Palette.hue_names()

  @theme_attr ~r/\[data-theme\s*=\s*"?([A-Za-z0-9_-]+)"?\]/
  @palette_attr ~r/\[data-palette\s*=\s*"?([A-Za-z0-9_-]+)"?\]/
  @hook_attr ~r/\[data-(active-)?color\s*=\s*"?([A-Za-z0-9_-]+)"?\]/

  @color_props ~w(color background background-color border border-color
    border-top-color border-right-color border-bottom-color border-left-color
    outline outline-color text-decoration-color caret-color accent-color fill
    stroke box-shadow text-shadow)
  @length_props ~w(font-size line-height letter-spacing padding padding-top
    padding-right padding-bottom padding-left padding-block padding-inline
    margin margin-top margin-right margin-bottom margin-left margin-block
    margin-inline gap row-gap column-gap width height min-width min-height
    max-width max-height inset inset-block inset-inline top right bottom left
    border-radius)

  @color_literal ~r/#[0-9a-fA-F]{3,8}\b|\b(?:rgba?|hsla?|oklch|oklab|lab|lch)\([^)]*\)/
  @length_literal ~r/(?<![\w.])(\d*\.?\d+)(px|rem|em|ch)\b/

  @doc false
  def audit(files, theme, opts \\ []) do
    css_files = Enum.filter(files, &css?/1)
    theme_entry = %{path: theme.path, content: theme.content}
    entries = [theme_entry | css_files]
    parsed = Map.new(entries, &{&1.path, parse(&1.content)})
    theme_defs = definitions(parsed[theme.path])

    findings =
      check_references(entries, parsed) ++
        check_themes(css_files, parsed, theme_defs) ++
        check_palettes(css_files, parsed) ++
        check_extra_hues(css_files, parsed, entries, opts) ++
        check_stale(theme, opts) ++
        check_raw(css_files, parsed, opts) ++
        check_unused(css_files, parsed, [theme_entry | files], opts) ++
        check_contrast(css_files, parsed, opts)

    findings = Enum.sort_by(findings, &{&1.file || "", &1.line || 0, &1.check})

    %{
      findings: findings,
      counts: count(findings),
      theme: %{path: theme.path, installed: theme.installed?}
    }
  end

  @doc """
  Audits the current project.

  Options (also read from `config :flint_ui, :audit`):

    * `:paths` — files, directories, or globs to scan (default `["lib", "assets"]`).
    * `:ignore` — path substrings to skip.
    * `:theme` — installed theme stylesheet (default `assets/css/flint.css`).
    * `:raw` — detect hardcoded colors and lengths (default `true`).
    * `:unused` — report unreferenced app tokens (default `false`).
    * `:contrast` — check palette label contrast (default `false`).
  """
  def run(opts \\ []) do
    opts = Keyword.merge(Application.get_env(:flint_ui, :audit, []), opts)
    theme_path = Keyword.get(opts, :theme, "assets/css/flint.css")

    entries =
      opts
      |> Keyword.get(:paths, ["lib", "assets"])
      |> sources(Keyword.get(opts, :ignore, []))

    {theme, files} =
      case Enum.find(entries, &(&1.path == theme_path)) do
        nil ->
          theme =
            if File.regular?(theme_path) do
              %{path: theme_path, content: File.read!(theme_path), installed?: true}
            else
              %{path: theme_path, content: Generator.theme_source(), installed?: false}
            end

          {theme, entries}

        entry ->
          {Map.put(entry, :installed?, true), List.delete(entries, entry)}
      end

    audit(files, theme, opts)
  end

  ## Sources

  defp sources(paths, ignore) do
    paths
    |> List.wrap()
    |> Enum.flat_map(&expand/1)
    |> Enum.uniq()
    |> Enum.reject(&ignored?(&1, ignore))
    |> Enum.sort()
    |> Enum.map(&%{path: &1, content: File.read!(&1)})
  end

  defp expand(source) when is_binary(source) do
    cond do
      glob?(source) ->
        Path.wildcard(source)

      File.dir?(source) ->
        Path.wildcard(Path.join(source, "**/*.{#{Enum.join(@extensions, ",")}}"))

      File.regular?(source) ->
        [source]

      true ->
        []
    end
  end

  defp glob?(source), do: String.contains?(source, ["*", "?", "{", "["])
  defp ignored?(path, ignore), do: Enum.any?(@skip ++ ignore, &String.contains?(path, &1))
  defp css?(entry), do: String.ends_with?(entry.path, ".css")

  ## CSS parsing

  # Innermost blocks only: `@media`/`@layer` wrappers contain braces and are
  # dropped, so a selector always maps to a flat declaration list.
  defp parse(css) do
    stripped = strip_comments(css)
    starts = line_starts(stripped)

    stripped
    |> scan_blocks()
    |> Enum.reject(&String.contains?(&1.body, "{"))
    |> Enum.map(fn block ->
      %{
        selector: block.selector,
        line: line_at(starts, block.selector_offset),
        declarations: declarations(stripped, starts, block.body, block.body_offset)
      }
    end)
  end

  defp strip_comments(css) do
    Regex.replace(~r/\/\*.*?\*\//s, css, fn comment ->
      String.replace(comment, ~r/[^\n]/, " ")
    end)
  end

  defp scan_blocks(css), do: scan(css, 0, 0, [], [])
  defp scan(css, i, _seg, _stack, acc) when i >= byte_size(css), do: Enum.reverse(acc)

  defp scan(css, i, seg_start, stack, acc) do
    case :binary.at(css, i) do
      ?{ ->
        selector = css |> binary_part(seg_start, i - seg_start) |> String.trim()
        scan(css, i + 1, i + 1, [{selector, seg_start, i + 1} | stack], acc)

      ?} ->
        case stack do
          [{selector, selector_offset, body_offset} | rest] ->
            block = %{
              selector: selector,
              selector_offset: selector_offset,
              body: binary_part(css, body_offset, i - body_offset),
              body_offset: body_offset
            }

            scan(css, i + 1, i + 1, rest, [block | acc])

          [] ->
            scan(css, i + 1, i + 1, stack, acc)
        end

      ?; when stack == [] ->
        scan(css, i + 1, i + 1, stack, acc)

      _ ->
        scan(css, i + 1, seg_start, stack, acc)
    end
  end

  defp declarations(_css, starts, body, body_offset) do
    ~r/([\w-]+)\s*:\s*([^;{}]+)/
    |> Regex.scan(body, return: :index)
    |> Enum.map(fn [{start, _}, {name_start, name_len}, {value_start, value_len}] ->
      %{
        name: binary_part(body, name_start, name_len),
        value: body |> binary_part(value_start, value_len) |> String.trim(),
        line: line_at(starts, body_offset + start)
      }
    end)
  end

  defp line_starts(css) do
    css
    |> :binary.matches("\n")
    |> Enum.map(fn {offset, _} -> offset + 1 end)
    |> then(&List.to_tuple([0 | &1]))
  end

  defp line_at(starts, offset), do: line_at(starts, offset, 0, tuple_size(starts) - 1)

  defp line_at(_starts, _offset, lo, hi) when lo >= hi, do: lo + 1

  defp line_at(starts, offset, lo, hi) do
    mid = div(lo + hi + 1, 2)

    if elem(starts, mid) <= offset do
      line_at(starts, offset, mid, hi)
    else
      line_at(starts, offset, lo, mid - 1)
    end
  end

  ## Checks

  defp check_references(entries, parsed) do
    defined =
      entries
      |> Enum.flat_map(fn entry -> definitions(parsed[entry.path]) |> MapSet.to_list() end)
      |> MapSet.new()

    for entry <- entries,
        block <- parsed[entry.path],
        decl <- block.declarations,
        ref <- refs(decl.value),
        not String.starts_with?(ref, "--_"),
        not MapSet.member?(defined, ref) do
      finding(
        :error,
        entry.path,
        decl.line,
        :undefined_token,
        "#{ref} is referenced but never defined; define it or fix the name"
      )
    end
    |> dedupe()
  end

  defp check_themes(app_css, parsed, theme_defs) do
    Enum.flat_map(app_css, fn entry ->
      Enum.flat_map(parsed[entry.path], fn block ->
        case theme_name(block.selector) do
          nil -> []
          name -> theme_findings(entry.path, block, name, theme_defs)
        end
      end)
    end)
  end

  defp theme_findings(path, block, name, theme_defs) do
    overrides =
      Enum.flat_map(block.declarations, fn decl ->
        cond do
          palette_token?(decl.name) ->
            [
              finding(
                :error,
                path,
                decl.line,
                :theme_palette_override,
                "theme #{inspect(name)} overrides #{decl.name}, a palette token; themes only override base tokens"
              )
            ]

          String.starts_with?(decl.name, "--fl-") and
              not MapSet.member?(theme_defs, decl.name) ->
            [
              finding(
                :error,
                path,
                decl.line,
                :theme_unknown_token,
                "theme #{inspect(name)} overrides #{decl.name}, which the theme does not define"
              )
            ]

          true ->
            []
        end
      end)

    scheme =
      for decl <- block.declarations, decl.name == "color-scheme" do
        finding(
          :error,
          path,
          decl.line,
          :theme_scheme,
          "theme #{inspect(name)} sets color-scheme; use data-color-scheme instead"
        )
      end

    shadow =
      if name in Enum.map(Theme.names(), &to_string/1) do
        [
          finding(
            :warning,
            path,
            block.line,
            :theme_shadows_preset,
            "theme #{inspect(name)} shadows a shipped preset; pick another name"
          )
        ]
      else
        []
      end

    overrides ++ scheme ++ shadow
  end

  defp check_palettes(app_css, parsed) do
    Enum.flat_map(app_css, fn entry ->
      Enum.flat_map(parsed[entry.path], fn block ->
        case palette_name(block.selector) do
          nil -> []
          name -> palette_findings(entry.path, block, name)
        end
      end)
    end)
  end

  defp palette_findings(path, block, name) do
    scheme =
      for decl <- block.declarations, decl.name == "color-scheme" do
        finding(
          :error,
          path,
          decl.line,
          :palette_scheme,
          "palette #{inspect(name)} sets color-scheme; use data-color-scheme instead"
        )
      end

    covered =
      Enum.count(@hues, fn hue ->
        Enum.any?(block.declarations, &(&1.name == "--fl-color-#{hue}"))
      end)

    coverage =
      if covered < length(@hues) do
        [
          finding(
            :info,
            path,
            block.line,
            :palette_partial,
            "palette #{inspect(name)} defines #{covered} of #{length(@hues)} hues; the rest inherit the default palette"
          )
        ]
      else
        []
      end

    scheme ++ coverage
  end

  defp check_extra_hues(app_css, parsed, entries, opts) do
    extra = opts |> Keyword.get(:extra_hues, Palette.extra_hues()) |> Enum.map(&to_string/1)

    defined =
      entries
      |> Enum.flat_map(fn entry -> definitions(parsed[entry.path]) |> MapSet.to_list() end)
      |> MapSet.new()

    fallback = fallback_path(app_css)

    missing_core =
      for hue <- extra, not MapSet.member?(defined, "--fl-color-#{hue}") do
        finding(
          :error,
          fallback,
          nil,
          :extra_hue_core,
          "config extra_hues includes #{inspect(hue)} but --fl-color-#{hue} is not defined; " <>
            "run mix flint.palette #{hue} --from <color>"
        )
      end

    missing_hooks =
      Enum.flat_map(extra, fn hue ->
        Enum.flat_map(
          [{"data-color", "--fl-tone"}, {"data-active-color", "--fl-active-tone"}],
          fn {attribute, prefix} ->
            block = hook_block(parsed, app_css, attribute, hue)
            missing = hook_missing(block, prefix)

            if missing == [] do
              []
            else
              {path, line} =
                case block do
                  {path, block} -> {path, block.line}
                  nil -> {fallback, nil}
                end

              [
                finding(
                  :error,
                  path,
                  line,
                  :extra_hue_hook,
                  "#{attribute}=#{inspect(hue)} is missing tones: #{Enum.join(missing, ", ")}"
                )
              ]
            end
          end
        )
      end)

    unknown_hooks =
      for entry <- app_css,
          block <- parsed[entry.path],
          {attribute, name} <- hook_names(block.selector),
          name not in @roles and name not in @hues and name not in extra do
        finding(
          :warning,
          entry.path,
          block.line,
          :unknown_hue_hook,
          "#{attribute}=#{inspect(name)} is not a known hue; color props will reject it"
        )
      end

    missing_core ++ missing_hooks ++ unknown_hooks
  end

  # A hook that is entirely absent is reported against the first scanned
  # stylesheet; a partial hook is reported at its block.
  defp hook_block(parsed, app_css, attribute, hue) do
    Enum.find_value(app_css, fn entry ->
      Enum.find_value(parsed[entry.path], fn block ->
        if hook?(block.selector, attribute, hue), do: {entry.path, block}
      end)
    end)
  end

  defp hook_missing(nil, _prefix), do: ["hook block"]

  defp hook_missing({_path, block}, prefix) do
    names = MapSet.new(block.declarations, & &1.name)
    expected = [prefix | Enum.map(@derived, &(prefix <> "-" <> &1))]
    Enum.reject(expected, &MapSet.member?(names, &1))
  end

  defp hook?(selector, attribute, hue) do
    Enum.any?(hook_names(selector), fn {attr, name} -> attr == attribute and name == hue end)
  end

  defp hook_names(selector) do
    @hook_attr
    |> Regex.scan(selector)
    |> Enum.map(fn [_, active, name] ->
      {if(active == "active-", do: "data-active-color", else: "data-color"), name}
    end)
  end

  defp check_stale(%{installed?: false, path: path}, _opts) do
    [
      finding(
        :info,
        path,
        nil,
        :theme_missing,
        "no installed theme at #{path}; auditing the library default"
      )
    ]
  end

  defp check_stale(%{installed?: true, path: path, content: content}, opts) do
    default = Keyword.get(opts, :default_theme) || Generator.theme_source()

    if declarations_map(content) == declarations_map(default) do
      []
    else
      [
        finding(
          :warning,
          path,
          nil,
          :theme_stale,
          "installed theme differs from the library default; run mix flint.theme, " <>
            "or move hand edits into your app stylesheet"
        )
      ]
    end
  end

  defp check_raw(app_css, parsed, opts) do
    if Keyword.get(opts, :raw, true) do
      for entry <- app_css,
          not generated?(entry.path),
          block <- parsed[entry.path],
          not String.starts_with?(String.trim(block.selector), "@theme"),
          decl <- block.declarations,
          not String.starts_with?(decl.name, "--"),
          literal = raw_literal(decl.name, decl.value) do
        finding(
          :warning,
          entry.path,
          decl.line,
          :raw_value,
          "raw #{literal} in #{decl.name}; use a --fl-* token"
        )
      end
    else
      []
    end
  end

  defp check_unused(app_css, parsed, entries, opts) do
    if Keyword.get(opts, :unused, false) do
      text = Enum.map_join(entries, "\n", & &1.content)

      app_css
      |> Enum.flat_map(fn entry ->
        for block <- parsed[entry.path],
            decl <- block.declarations,
            String.starts_with?(decl.name, "--fl-"),
            references(text, decl.name) == 0 do
          finding(
            :info,
            entry.path,
            decl.line,
            :unused_token,
            "#{decl.name} is declared but never referenced by var()"
          )
        end
      end)
      |> Enum.uniq_by(& &1.message)
    else
      []
    end
  end

  defp check_contrast(app_css, parsed, opts) do
    if Keyword.get(opts, :contrast, false) do
      hues =
        @hues ++
          (opts |> Keyword.get(:extra_hues, Palette.extra_hues()) |> Enum.map(&to_string/1))

      defined =
        parsed
        |> Map.values()
        |> Enum.flat_map(&Enum.flat_map(&1, fn block -> block.declarations end))
        |> Map.new(&{&1.name, &1.value})

      Enum.flat_map(app_css, fn entry ->
        Enum.flat_map(parsed[entry.path], fn block ->
          block_contrast(entry.path, block, hues, defined)
        end)
      end)
    else
      []
    end
  end

  defp block_contrast(path, block, hues, defined) do
    values = Map.new(block.declarations, &{&1.name, &1.value})

    for hue <- hues,
        core = resolve(values["--fl-color-#{hue}"], values, defined),
        label = resolve(values["--fl-color-#{hue}-on"], values, defined),
        score = ratio(core, label),
        is_number(score) and score < Tone.aa() do
      finding(
        :warning,
        path,
        block.line,
        :contrast,
        "#{hue} label contrast is #{Float.round(score, 1)}:1, below AA (#{Tone.aa()}:1)"
      )
    end
  end

  defp ratio(nil, _label), do: nil
  defp ratio(_core, nil), do: nil

  defp ratio(core, label) do
    with {:ok, core} <- Color.parse(core),
         {:ok, label} <- Color.parse(label) do
      Tone.ratio(core.css, label.css)
    else
      _ -> nil
    end
  end

  defp resolve(value, values, defined, depth \\ 0)
  defp resolve(nil, _values, _defined, _depth), do: nil
  defp resolve(_value, _values, _defined, depth) when depth > 3, do: nil

  defp resolve(value, values, defined, depth) do
    value = String.trim(value)

    case Regex.run(~r/^var\(\s*(--[\w-]+)\s*\)$/, value) do
      [_, name] ->
        resolve(values[name] || defined[name], values, defined, depth + 1)

      _ ->
        if String.contains?(value, ["var(", "light-dark(", "color-mix("]),
          do: nil,
          else: value
    end
  end

  ## Helpers

  defp definitions(blocks) do
    blocks
    |> Enum.flat_map(& &1.declarations)
    |> Enum.map(& &1.name)
    |> MapSet.new()
  end

  defp declarations_map(css) do
    css
    |> parse()
    |> Enum.flat_map(& &1.declarations)
    |> Map.new(&{&1.name, String.replace(&1.value, ~r/\s+/, " ")})
  end

  # A var() with a fallback is an optional component input, not a missing
  # token: the fallback makes the reference safe by design.
  defp refs(value) do
    ~r/var\(\s*(--[\w-]+)\s*([,)])/
    |> Regex.scan(value)
    |> Enum.reject(fn [_, _name, delimiter] -> delimiter == "," end)
    |> Enum.map(fn [_, name, _delimiter] -> name end)
  end

  defp references(text, name), do: length(:binary.matches(text, "var(" <> name))

  defp palette_token?(name) do
    case name do
      "--fl-color-" <> rest ->
        Enum.any?(@hues, &(rest == &1 or String.starts_with?(rest, &1 <> "-")))

      _ ->
        false
    end
  end

  defp theme_name(selector) do
    case Regex.run(@theme_attr, selector) do
      [_, name] -> name
      _ -> nil
    end
  end

  defp palette_name(selector) do
    case Regex.run(@palette_attr, selector) do
      [_, name] -> name
      _ -> nil
    end
  end

  defp generated?(path) do
    path |> Path.basename() |> then(&(&1 in @generated))
  end

  defp fallback_path([%{path: path} | _]), do: path
  defp fallback_path(_), do: nil

  defp raw_literal(property, value) do
    cond do
      property in @color_props -> color_literal(value)
      property in @length_props -> length_literal(value)
      true -> nil
    end
  end

  defp color_literal(value) do
    case Regex.run(@color_literal, value) do
      [literal | _] -> literal
      _ -> nil
    end
  end

  defp length_literal(value) do
    @length_literal
    |> Regex.scan(value)
    |> Enum.find_value(fn [literal, number, unit] ->
      if number in ["0", "1"] and unit == "px", do: nil, else: literal
    end)
  end

  defp finding(severity, file, line, check, message) do
    %{severity: severity, file: file, line: line, check: check, message: message}
  end

  defp count(findings) do
    %{
      error: Enum.count(findings, &(&1.severity == :error)),
      warning: Enum.count(findings, &(&1.severity == :warning)),
      info: Enum.count(findings, &(&1.severity == :info))
    }
  end

  defp dedupe(findings), do: Enum.uniq_by(findings, &{&1.file, &1.line, &1.message})
end
