defmodule FlintUI.Palette.CSS do
  @moduledoc """
  Renders the color layer into theme stylesheet parts.

  Each hue emits its `50..950` ramp plus five derived tokens:

    * `--fl-color-{hue}` — the core fill (see `FlintUI.Palette.core_shade/1`);
    * `--fl-color-{hue}-on` — the label on that fill;
    * `--fl-color-{hue}-text` — the most saturated AA shade for colored text on
      the chrome or a soft fill;
    * `--fl-color-{hue}-soft` — the tinted fill;
    * `--fl-color-{hue}-soft-border` — the matching tinted edge.

  Derived tokens reference the ramp rather than literal colors wherever
  possible, so remapping a hue's eleven shade variables in an app stylesheet
  updates its label, text tokens, and tinted treatments at the same time.

  The default palette renders under `:root` (and
  `[data-palette="<name>"]`, for nested scoping); other palettes render under
  `:root[data-palette="<name>"], [data-palette="<name>"]`. The `:root[...]`
  half makes a named palette outrank the default by specificity rather than by
  coming later in the stylesheet. The default palette is the baseline, so it
  stays applied even when `data-palette` holds a value with no stylesheet (an
  app may render `data-palette="default"` until a palette is chosen).
  `render_hooks/1` emits the `data-color` tone hooks, `render_color_tokens/0`
  emits the role aliases and chrome ladder, and `render_custom_hue/3` combines a
  generated ramp with its hooks for `mix flint.palette`.
  """

  alias FlintUI.Palette
  alias FlintUI.Palette.Tone

  @doc """
  Renders the `data-color` and `data-active-color` tone hooks.

  The hooks cover semantic roles plus the canonical palette hues by default.
  Pass `:hues` and `:roles` to render a different set, as `mix flint.palette`
  does for one custom hue.
  """
  def render_hooks(opts \\ []) do
    roles = Keyword.get(opts, :roles, Palette.role_names())
    hues = Keyword.get(opts, :hues, Palette.hue_names())

    base =
      Enum.map_join(roles, "\n", &role_hook("data-color", &1)) <>
        Enum.map_join(hues, "\n", &hue_hook("data-color", &1))

    active =
      Enum.map_join(roles ++ hues, "\n", &hue_hook("data-active-color", &1))

    """
    /* Color hooks. One selected color, one five-token tone set.
     *
     * `data-color` is the base tone; `data-active-color` is the toggled tone.
     * Components read `--fl-tone*` / `--fl-active-tone*`, so a role and a palette
     * hue are interchangeable. Raw colors write the same inputs inline, and an
     * omitted hook (for example `color="inherit"`) lets the parent tone through.
     */

    @layer components {
    #{indent(String.trim_trailing(base))}

    #{indent(String.trim_trailing(active))}
    }
    """
  end

  defp role_hook(attribute, role) do
    """
    :where([#{attribute}="#{role}"]) {
        --fl-tone: var(--fl-color-#{role});
        --fl-tone-on: var(--fl-color-#{role}-on);
        --fl-tone-text: var(--fl-color-#{role}-text);
        --fl-tone-soft: var(--fl-color-#{role}-soft);
        --fl-tone-soft-border: var(--fl-color-#{role}-soft-border);
    }
    """
  end

  defp hue_hook(attribute, hue) do
    prefix = if attribute == "data-active-color", do: "--fl-active-tone", else: "--fl-tone"

    """
    :where([#{attribute}="#{hue}"]) {
        #{prefix}: var(--fl-color-#{hue});
        #{prefix}-on: var(--fl-color-#{hue}-on);
        #{prefix}-text: var(--fl-color-#{hue}-text);
        #{prefix}-soft: var(--fl-color-#{hue}-soft);
        #{prefix}-soft-border: var(--fl-color-#{hue}-soft-border);
    }
    """
  end

  @doc """
  Renders a standalone stylesheet part for one app-defined hue.

  The block contains the eleven shades, the five derived tokens, and the base
  and active hooks. Import it after `flint.css` and add the hue to
  `config :flint_ui, extra_hues: [...]`.
  """
  def render_custom_hue(name, shades, opts \\ []) do
    hue = to_string(name)
    core = Keyword.get(opts, :core, 600)

    tokens =
      Tone.palette_tokens(hue, shades,
        core: core,
        contrast: Keyword.get(opts, :contrast),
        surfaces: Tone.reference_surfaces(Palette.Tailwind.shades(:gray))
      )

    hooks = render_hooks(roles: [], hues: [hue])

    """
    /* Custom palette hue `#{hue}`. Import after flint.css. */
    :root {
    #{indent(tokens_block(hue, shades, tokens))}
    }

    #{hooks}\
    """
  end

  @doc """
  Renders the CSS block for `source`.

  Options:

    * `:default` — render under `:root` as well as the palette selector.
    * `:contrast` — the target ratio for labels and text shades: `:aa`
      (default), `:aaa`, or an explicit number.
    * `:selector` — render under this selector instead of the data-palette
      hooks (used by preset and import rendering).
  """
  def render_palette(source, opts \\ []) do
    target = Tone.target(Keyword.get(opts, :contrast))
    surfaces = Tone.reference_surfaces(source.shades(:gray))

    hues =
      source
      |> source_hues()
      |> Enum.map_join("\n\n", fn hue ->
        hue_tokens(hue, source.shades(hue),
          core: Palette.core_shade(hue),
          contrast: target,
          surfaces: surfaces
        )
      end)

    "#{selector(source, opts)} {\n#{indent(hues)}\n}\n"
  end

  defp source_hues(source), do: source.colors()

  # The default palette is the baseline: it must apply even when `data-palette`
  # carries a value with no stylesheet. Named palettes beat it by specificity,
  # so selecting one does not depend on part order. `:selector` overrides the
  # whole selector (a preset or import rendering the ramps under its own
  # selector instead of the data-palette hooks).
  defp selector(source, opts) do
    cond do
      custom = Keyword.get(opts, :selector) ->
        custom

      Keyword.get(opts, :default, false) ->
        ~s|:root,\n[data-palette="#{source.name()}"]|

      true ->
        ~s|:root[data-palette="#{source.name()}"],\n[data-palette="#{source.name()}"]|
    end
  end

  @doc """
  Renders the eleven shades and five derived tokens for one hue.

  `core` defaults to `FlintUI.Palette.core_shade/1`; pass `:core` to pin a
  different shade. This is the block the palette parts and `mix flint.palette`
  share.
  """
  def hue_tokens(hue, shades, opts \\ []) do
    core = Keyword.get(opts, :core, Palette.core_shade(hue))

    tokens =
      Tone.palette_tokens(hue, shades,
        core: core,
        contrast: Keyword.get(opts, :contrast),
        surfaces: Keyword.get(opts, :surfaces)
      )

    tokens_block(hue, shades, tokens)
  end

  defp tokens_block(hue, shades, tokens) do
    scale =
      Enum.map_join(Palette.shade_keys(), "\n", fn shade ->
        "--fl-color-#{hue}-#{shade}: #{shade_value(shades, shade)};"
      end)

    footer = """
    --fl-color-#{hue}: #{tokens.fill};
    --fl-color-#{hue}-on: #{tokens.on};
    --fl-color-#{hue}-text: #{tokens.text};
    --fl-color-#{hue}-soft: #{tokens.soft};
    --fl-color-#{hue}-soft-border: #{tokens.soft_border};\
    """

    scale <> "\n\n" <> footer
  end

  defp shade_value(shades, shade), do: Map.get(shades, shade, Map.get(shades, to_string(shade)))

  @doc """
  Renders the semantic role aliases and the chrome ladder.

  The chrome is generated from the same mix percentages
  `FlintUI.Palette.Tone.reference_surfaces/1` uses, so palette text tokens and
  the painted surfaces cannot drift.
  """
  def render_color_tokens do
    chrome = Tone.chrome()

    """
    :root {
        --fl-tint-opacity: 0.9;

        /* Neutral is the page-opposite ink, not a hue alias. */
    #{indent(neutral_tokens(chrome))}

        /* Each role aliases a palette hue: fill, label, text, tint, edge. */
    #{indent(role_tokens())}

        /* Chrome ladder. Each scheme derives from its own surface base, so
           light and dark chrome can carry different hues and strengths.
           Change the page tint/lift to retune every surface. */
        --fl-surface-base-light: var(--fl-color-gray-950);
        --fl-surface-base-dark: var(--fl-color-gray-950);
        --fl-surface-ink: light-dark(var(--fl-surface-base-light), color-mix(in oklab, oklch(1 0 0) #{pct(chrome.ink_dark)}%, var(--fl-surface-base-dark)));

        --fl-surface-page-tint: 0%;
        --fl-surface-page-lift: 0%;
        --fl-surface-hue-strength-light: 100%;
        --fl-surface-hue-strength-dark: 100%;

        --fl-surface-page-light: color-mix(in oklab, var(--fl-surface-base-light) calc(#{pct(chrome.page_tint)}% + var(--fl-surface-page-tint)), oklch(1 0 0));
        --fl-surface-page-dark: color-mix(in oklab, oklch(1 0 0) var(--fl-surface-page-lift), var(--fl-surface-base-dark));

        --fl-color-background: light-dark(var(--fl-surface-page-light), var(--fl-surface-page-dark));
        --fl-color-surface: light-dark(
            color-mix(in oklab, oklch(1 0 0) calc(#{pct(chrome.surface_light)}% - var(--fl-surface-page-tint)), var(--fl-surface-base-light)),
            color-mix(in oklab, oklch(1 0 0) calc(#{pct(chrome.surface_dark)}% + var(--fl-surface-page-lift)), var(--fl-surface-base-dark))
        );
        --fl-color-surface-subtle: color-mix(in oklab, var(--fl-surface-ink) #{pct(chrome.subtle)}%, var(--fl-color-surface));
        --fl-color-surface-strong: color-mix(in oklab, var(--fl-surface-ink) #{pct(chrome.strong)}%, var(--fl-color-surface));
        --fl-color-surface-raised: light-dark(
            color-mix(in oklab, oklch(1 0 0) calc(100% - var(--fl-surface-page-tint)), var(--fl-surface-base-light)),
            color-mix(in oklab, oklch(1 0 0) calc(#{pct(chrome.raised_dark)}% + var(--fl-surface-page-lift)), var(--fl-surface-base-dark))
        );

        --fl-color-inverted: light-dark(var(--fl-color-gray-900), oklch(1 0 0));

        --fl-text-base: light-dark(var(--fl-color-gray-700), var(--fl-color-gray-200));
        --fl-color-text: var(--fl-text-base);
        --fl-color-text-highlighted: light-dark(color-mix(in oklab, var(--fl-text-base) 55%, oklch(0% 0 0)), oklch(1 0 0));
        --fl-color-text-toned: light-dark(color-mix(in oklab, var(--fl-text-base) 82%, oklch(1 0 0)), color-mix(in oklab, var(--fl-text-base) 87%, oklch(0% 0 0)));
        --fl-color-text-muted: light-dark(color-mix(in oklab, var(--fl-text-base) 72%, oklch(1 0 0)), color-mix(in oklab, var(--fl-text-base) 77%, oklch(0% 0 0)));
        --fl-color-text-dimmed: light-dark(color-mix(in oklab, var(--fl-text-base) 47%, oklch(1 0 0)), color-mix(in oklab, var(--fl-text-base) 60%, oklch(0% 0 0)));
        --fl-color-text-inverted: light-dark(oklch(1 0 0), var(--fl-color-gray-800));

        --fl-color-border-subtle: color-mix(in oklab, var(--fl-surface-ink) #{pct(chrome.border_subtle)}%, var(--fl-color-surface));
        --fl-color-border: color-mix(in oklab, var(--fl-surface-ink) #{pct(chrome.border)}%, var(--fl-color-surface));
        --fl-color-border-strong: color-mix(in oklab, var(--fl-surface-ink) #{pct(chrome.border_strong)}%, var(--fl-color-surface));
        /* Neutral surface edge shared by fields and neutral controls. */
        --fl-color-border-control: color-mix(in oklab, var(--fl-color-neutral) #{pct(chrome.neutral_soft_border)}%, var(--fl-color-surface));
        --fl-color-ring: light-dark(var(--fl-color-gray-400), var(--fl-color-gray-500));

        --fl-border-strength-soft: 30%;
        --fl-border-strength-solid: 15%;

        /* Disabled controls dim with this opacity instead of swapping fills. */
        --fl-disabled-opacity: 0.5;

        --fl-focus-ring-width: 3px;
        --fl-focus-ring-offset: 0px;
        --fl-focus-ring-style: solid;
        --fl-focus-ring-alpha: 20%;
        --fl-focus-ring-color: var(--fl-color-blue-500);
        --fl-focus-border-color: var(--fl-focus-ring-color);
        --fl-focus-color-danger: var(--fl-color-danger);
    }
    """
  end

  defp neutral_tokens(chrome) do
    """
    --fl-color-neutral: light-dark(var(--fl-color-gray-900), var(--fl-color-gray-200));
    --fl-color-neutral-on: light-dark(var(--fl-color-gray-50), var(--fl-color-gray-950));
    --fl-color-neutral-text: light-dark(var(--fl-color-gray-900), var(--fl-color-gray-200));
    --fl-color-neutral-soft: light-dark(
        color-mix(in oklab, var(--fl-color-neutral) #{pct(chrome.neutral_soft_light)}%, var(--fl-color-surface)),
        color-mix(in oklab, var(--fl-color-neutral) #{pct(chrome.neutral_soft_dark)}%, var(--fl-color-surface))
    );
    --fl-color-neutral-soft-border: var(--fl-color-border-control);\
    """
  end

  defp role_tokens do
    Palette.roles()
    |> Enum.reject(&(&1 == :neutral))
    |> Enum.map_join("\n\n", fn role ->
      hue = Palette.role_hue(role)

      Enum.map_join(["", "-on", "-text", "-soft", "-soft-border"], "\n", fn suffix ->
        "--fl-color-#{role}#{suffix}: var(--fl-color-#{hue}#{suffix});"
      end)
    end)
  end

  defp pct(value) do
    value
    |> Kernel.*(100)
    |> Float.round(2)
    |> Float.to_string()
    |> String.replace_suffix(".0", "")
  end

  defp indent(text) do
    text
    |> String.split("\n")
    |> Enum.map_join("\n", fn
      "" -> ""
      line -> "    " <> line
    end)
  end
end
