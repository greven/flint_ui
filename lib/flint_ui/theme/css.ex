defmodule FlintUI.Theme.CSS do
  @moduledoc """
  Renders a preset's token overrides from its settings map.

  Only the token layer of the settings renders here: fonts, role colors, the
  neutral ramp, radius, and the style cranks (focus, focus color, motion,
  surface light/dark, type scale, type size, tracking, leading, elevation, background). Document attributes (scheme,
  icon set) and component props (size, variants, depth) have no CSS
  representation — they apply through their own layers (see `FlintUI.Theme`).
  The palette crank renders the selected palette's ramps under the same
  selector.

  Only fields that differ from `FlintUI.Preset.defaults/0` emit declarations,
  so a preset overrides exactly the tokens it changes. Role colors alias the
  palette (or the neutral ink) rather than literal colors, keeping palette and
  scheme composition intact.

  The crank mappings below are the single source for three consumers: preset
  rendering (`render/3`), the manual attribute blocks (`attribute_blocks/0`,
  emitted as a generated part so `data-focus` and `data-type-scale` keep
  working), and the builder's inline applier (`client_declarations/0`).
  """

  alias FlintUI.{Fonts, Palette, Preset}
  alias FlintUI.Palette.Tailwind

  @role_fields [:primary, :success, :info, :warning, :danger]
  @tone_suffixes ["", "-on", "-text", "-soft", "-soft-border"]

  # Token-layer crank fields, rendered from these mappings. Each field's
  # default value (the first preset value) maps to no declarations.
  @crank_fields [
    :focus,
    :focus_color,
    :motion,
    :surface_light,
    :surface_light_strength,
    :surface_dark,
    :surface_dark_strength,
    :type_scale,
    :font_size,
    :tracking,
    :leading,
    :elevation,
    :background_light,
    :background_dark
  ]

  @crank_styles %{
    focus: %{
      "ring" => [],
      "outline" => [
        ["--fl-focus-ring-width", "2px"],
        ["--fl-focus-ring-offset", "2px"],
        ["--fl-focus-ring-alpha", "100%"],
        ["--fl-focus-border-color", "initial"]
      ],
      "inset" => [
        ["--fl-focus-ring-width", "2px"],
        ["--fl-focus-ring-offset", "-2px"],
        ["--fl-focus-ring-alpha", "100%"],
        ["--fl-focus-border-color", "initial"]
      ]
    },
    motion: %{
      "full" => [],
      "reduced" => [
        ["--fl-duration-fast", "75ms"],
        ["--fl-duration-base", "100ms"],
        ["--fl-duration-slow", "150ms"],
        ["--fl-motion-loop-duration", "2s"]
      ],
      "none" => [
        ["--fl-duration-fast", "0ms"],
        ["--fl-duration-base", "0ms"],
        ["--fl-duration-slow", "0ms"],
        ["--fl-motion-loop", "paused"]
      ]
    },
    # The fluid clamps multiply by `--fl-font-size-factor` so the type_scale
    # and font_size cranks compose instead of overriding each other.
    type_scale: %{
      "static" => [],
      "fluid" => [
        [
          "--fl-font-size-xs",
          "calc(clamp(0.75rem, calc(0.7321rem + 0.0893vw), 0.8125rem) * var(--fl-font-size-factor))"
        ],
        [
          "--fl-font-size-sm",
          "calc(clamp(0.875rem, calc(0.8571rem + 0.0893vw), 0.9375rem) * var(--fl-font-size-factor))"
        ],
        [
          "--fl-font-size-md",
          "calc(clamp(1rem, calc(0.9821rem + 0.0893vw), 1.0625rem) * var(--fl-font-size-factor))"
        ],
        [
          "--fl-font-size-lg",
          "calc(clamp(1.125rem, calc(1.1071rem + 0.0893vw), 1.1875rem) * var(--fl-font-size-factor))"
        ],
        [
          "--fl-font-size-xl",
          "calc(clamp(1.25rem, calc(1.2143rem + 0.1786vw), 1.375rem) * var(--fl-font-size-factor))"
        ],
        [
          "--fl-font-size-2xl",
          "calc(clamp(1.5rem, calc(1.4643rem + 0.1786vw), 1.625rem) * var(--fl-font-size-factor))"
        ],
        [
          "--fl-font-size-3xl",
          "calc(clamp(1.875rem, calc(1.8036rem + 0.3571vw), 2.125rem) * var(--fl-font-size-factor))"
        ],
        [
          "--fl-font-size-4xl",
          "calc(clamp(2.25rem, calc(2.1429rem + 0.5357vw), 2.625rem) * var(--fl-font-size-factor))"
        ],
        [
          "--fl-font-size-5xl",
          "calc(clamp(3rem, calc(2.8571rem + 0.7143vw), 3.5rem) * var(--fl-font-size-factor))"
        ],
        [
          "--fl-font-size-6xl",
          "calc(clamp(3.75rem, calc(3.5357rem + 1.0714vw), 4.5rem) * var(--fl-font-size-factor))"
        ]
      ]
    },
    # Type size retunes the whole scale through the shared factor token, so it
    # composes with the fluid clamps and the line-height ratios.
    font_size: %{
      "standard" => [],
      "compact" => [["--fl-font-size-factor", "0.875"]],
      "large" => [["--fl-font-size-factor", "1.125"]]
    },
    # Tracking shifts every letter-spacing step by one token step.
    tracking: %{
      "standard" => [],
      "tight" => [["--fl-font-tracking-offset", "-0.025em"]],
      "wide" => [["--fl-font-tracking-offset", "0.025em"]]
    },
    # Leading retunes every line-height ratio through the shared factor token.
    leading: %{
      "standard" => [],
      "tight" => [["--fl-line-height-factor", "0.9"]],
      "relaxed" => [["--fl-line-height-factor", "1.1"]]
    },
    elevation: %{
      "standard" => [],
      # Flat kills the visible depth: card and control drop shadows, the
      # shared shadow tokens they read, the popover shadow scale, and the
      # control rim alphas.
      "flat" => [
        ["--fl-card-shadow", "0 0 #0000"],
        ["--fl-control-shadow", "0 0 #0000"],
        ["--fl-shadow-base", "0 0 #0000"],
        ["--fl-shadow-xs", "0 0 #0000"],
        ["--fl-shadow-sm", "0 0 #0000"],
        ["--fl-elevation-level", "1"],
        ["--fl-control-depth", "0"]
      ],
      # Deep pushes the popover/card shadow scale from 1.4 to 2.2 and gives
      # controls a medium drop shadow with stronger rims.
      "deep" => [
        ["--fl-elevation-level", "3"],
        ["--fl-elevation-step", "0.6"],
        ["--fl-control-shadow", "var(--fl-shadow-md)"],
        ["--fl-control-depth", "1.5"],
        ["--fl-shadow-base", "var(--fl-shadow-sm)"]
      ]
    },
    # Background shifts the whole chrome ladder along the base↔white axis:
    # the page tint darkens the light ladder, the page lift lightens the dark
    # one, and the page/surface/raised steps stay constant by construction.
    background_light: %{
      "standard" => [],
      "tinted" => [["--fl-surface-page-tint", "2%"]],
      "deep" => [["--fl-surface-page-tint", "4%"]]
    },
    background_dark: %{
      "standard" => [],
      "lifted" => [["--fl-surface-page-lift", "2%"]],
      "bright" => [["--fl-surface-page-lift", "4%"]]
    },
    # Surface strength tempers a non-neutral surface hue by mixing it with
    # the neutral gray base at a lower percentage, so each scheme's chrome
    # ladder picks up a hint of the hue instead of the full 950 shade.
    surface_light_strength: %{
      "standard" => [],
      "soft" => [["--fl-surface-hue-strength-light", "50%"]],
      "subtle" => [["--fl-surface-hue-strength-light", "25%"]]
    },
    surface_dark_strength: %{
      "standard" => [],
      "soft" => [["--fl-surface-hue-strength-dark", "50%"]],
      "subtle" => [["--fl-surface-hue-strength-dark", "25%"]]
    }
  }

  # Crank fields that also keep a manual attribute mechanism; the blocks are
  # generated from the same mappings.
  @attribute_fields [focus: "data-focus", type_scale: "data-type-scale"]

  @doc """
  Renders the token declarations for `settings` (a partial map merged over the
  defaults), one `--fl-*` per line, without a selector block.
  """
  def declarations(settings) do
    defaults = Preset.defaults()
    settings = Map.merge(defaults, settings)

    [
      font_declarations(settings, defaults),
      radius_declaration(settings, defaults),
      role_declarations(settings, defaults),
      neutral_declarations(settings, defaults),
      crank_declaration_list(settings)
    ]
    |> List.flatten()
    |> Enum.reject(&is_nil/1)
  end

  @doc """
  Renders a full CSS block for `settings` under `selector`, with optional
  extra declaration lines (the import task passes the scheme declaration).
  The palette crank appends the selected palette's ramps under the same
  selector. Returns `""` when there is nothing to override.
  """
  def render(settings, selector, extra \\ nil) do
    settings = Map.merge(Preset.defaults(), settings)

    blocks =
      [block(selector, declarations(settings) ++ List.wrap(extra))] ++
        palette_blocks(settings, selector)

    blocks
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n")
  end

  @doc "Renders the stylesheet part for a shipped preset from `FlintUI.Theme`."
  def render_theme(theme) do
    name = Atom.to_string(theme.name)
    label = name |> String.replace("_", " ") |> String.capitalize()

    case render(Map.get(theme, :settings, %{}), ~s([data-theme="#{name}"])) do
      "" ->
        ""

      css ->
        "/* #{label} preset (data-theme=\"#{name}\"), generated from its settings. */\n#{css}"
    end
  end

  @doc """
  The declaration pairs for one crank field value. The field's default value
  returns no declarations.
  """
  def field_declarations(field, value) do
    if value == Map.fetch!(Preset.defaults(), field) do
      []
    else
      case field do
        :focus_color -> focus_color_declarations(value)
        :surface_light -> surface_declarations(value, "light")
        :surface_dark -> surface_declarations(value, "dark")
        _ -> Map.get(@crank_styles[field] || %{}, value, [])
      end
    end
  end

  @doc """
  Renders the manual attribute blocks (`data-focus`, `data-type-scale`) from
  the crank mappings, emitted as a generated part after `tokens.css`.
  """
  def attribute_blocks do
    @attribute_fields
    |> Enum.flat_map(fn {field, attribute} ->
      @crank_styles
      |> Map.get(field, %{})
      |> Enum.reject(fn {_value, declarations} -> declarations == [] end)
      |> Enum.map(fn {value, declarations} ->
        block(~s([#{attribute}="#{value}"]), declaration_strings(declarations))
      end)
    end)
    |> Enum.join("\n")
  end

  @doc """
  Field => value => declaration pairs as JSON-ready data, for the builder's
  inline applier (the same mappings `render/3` uses).
  """
  def client_declarations do
    Map.new(@crank_fields, fn field ->
      {Atom.to_string(field),
       Map.new(Preset.values(field), fn value ->
         {value, field_declarations(field, value)}
       end)}
    end)
  end

  # Baseline declarations for each crank field's default value. When a theme
  # preset overrides a crank field and the user explicitly picks the default
  # value, the default maps to no declarations, so the theme's CSS would win.
  @baseline_crank_declarations %{
    "focus" => [
      ["--fl-focus-ring-width", "3px"],
      ["--fl-focus-ring-offset", "0px"],
      ["--fl-focus-ring-alpha", "20%"],
      ["--fl-focus-border-color", "var(--fl-focus-ring-color)"]
    ],
    "focus_color" => [
      ["--fl-focus-ring-color", "var(--fl-color-blue-500)"]
    ],
    "motion" => [
      ["--fl-duration-fast", "150ms"],
      ["--fl-duration-base", "200ms"],
      ["--fl-duration-slow", "300ms"],
      ["--fl-motion-loop", "running"]
    ],
    "surface_light" => [
      ["--fl-surface-base-light", "var(--fl-color-gray-950)"]
    ],
    "surface_light_strength" => [
      ["--fl-surface-hue-strength-light", "100%"]
    ],
    "surface_dark" => [
      ["--fl-surface-base-dark", "var(--fl-color-gray-950)"]
    ],
    "surface_dark_strength" => [
      ["--fl-surface-hue-strength-dark", "100%"]
    ],
    "font_size" => [
      ["--fl-font-size-factor", "1"]
    ],
    "tracking" => [
      ["--fl-font-tracking-offset", "0em"]
    ],
    "leading" => [
      ["--fl-line-height-factor", "1"]
    ],
    "elevation" => [
      ["--fl-card-shadow", "var(--fl-elevation-depth)"],
      ["--fl-control-shadow", "var(--fl-shadow-base)"],
      ["--fl-shadow-base", "0 1px 2px 0 light-dark(#0000000d, #0000004d)"],
      ["--fl-shadow-xs", "0 1px 2px 0 rgb(0 0 0 / 5%)"],
      ["--fl-shadow-sm", "0 1px 3px 0 rgb(0 0 0 / 10%), 0 1px 2px -1px rgb(0 0 0 / 10%)"],
      ["--fl-elevation-level", "2"],
      ["--fl-elevation-step", "0.4"],
      ["--fl-control-depth", "1"]
    ],
    "background_light" => [
      ["--fl-surface-page-tint", "0%"]
    ],
    "background_dark" => [
      ["--fl-surface-page-lift", "0%"]
    ]
  }

  @doc """
  Field baseline declaration pairs for the builder's inline applier.
  """
  def client_baseline_declarations do
    @baseline_crank_declarations
  end

  @doc """
  The `@import` lines loading the downloadable fonts a settings map uses,
  deduplicated. System fonts need no import; a heading that inherits the body
  stack is covered by the body's import.
  """
  def font_imports(settings) do
    settings = Map.merge(Preset.defaults(), settings)

    [:body_font, :heading_font, :code_font]
    |> Enum.map(&Map.fetch!(settings, &1))
    |> Enum.uniq()
    |> Enum.map(&Fonts.stylesheet/1)
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
    |> Enum.map(fn url -> "@import url(\"#{url}\");" end)
  end

  defp focus_color_declarations("neutral"),
    do: [["--fl-focus-ring-color", "var(--fl-color-neutral)"]]

  defp focus_color_declarations("primary"),
    do: [["--fl-focus-ring-color", "var(--fl-color-primary)"]]

  defp focus_color_declarations(hue),
    do: [["--fl-focus-ring-color", "var(--fl-color-#{hue}-500)"]]

  defp surface_declarations(hue, scheme),
    do: [
      [
        "--fl-surface-base-#{scheme}",
        "color-mix(in oklab, var(--fl-color-#{hue}-950) var(--fl-surface-hue-strength-#{scheme}, 100%), var(--fl-color-gray-950))"
      ]
    ]

  defp crank_declaration_list(settings) do
    Enum.flat_map(@crank_fields, fn field ->
      settings
      |> Map.fetch!(field)
      |> then(&field_declarations(field, &1))
      |> declaration_strings()
    end)
  end

  defp palette_blocks(settings, selector) do
    default = Preset.defaults().palette

    case settings.palette do
      ^default ->
        []

      value ->
        case Enum.find(Palette.palettes(), &(Atom.to_string(&1.name) == value)) do
          nil -> []
          palette -> [Palette.CSS.render_palette(palette.module, selector: selector)]
        end
    end
  end

  defp font_declarations(settings, defaults) do
    [
      font_declaration(:body_font, "--fl-font-sans", settings, defaults),
      font_declaration(:heading_font, "--fl-font-heading", settings, defaults),
      font_declaration(:code_font, "--fl-font-mono", settings, defaults)
    ]
  end

  defp font_declaration(field, token, settings, defaults) do
    value = Map.fetch!(settings, field)

    if value != Map.fetch!(defaults, field) do
      "#{token}: #{Fonts.stack(value)};"
    end
  end

  defp radius_declaration(settings, defaults) do
    if settings.radius != defaults.radius do
      "--fl-radius: #{settings.radius};"
    end
  end

  defp role_declarations(settings, defaults) do
    Enum.flat_map(@role_fields, fn field ->
      value = Map.fetch!(settings, field)

      if value != Map.fetch!(defaults, field) do
        Enum.map(@tone_suffixes, fn suffix ->
          "--fl-color-#{field}#{suffix}: var(--fl-color-#{value}#{suffix});"
        end)
      else
        []
      end
    end)
  end

  defp neutral_declarations(settings, defaults) do
    if settings.neutral != defaults.neutral do
      settings.neutral
      |> String.to_existing_atom()
      |> Tailwind.neutral_shades()
      |> Enum.map(fn {shade, value} -> "--fl-color-gray-#{shade}: #{value};" end)
    end
  end

  defp declaration_strings(pairs) do
    Enum.map(pairs, fn [property, value] -> "#{property}: #{value};" end)
  end

  defp block(_selector, []), do: ""

  defp block(selector, declarations) do
    "#{selector} {\n#{indent(declarations)}\n}"
  end

  defp indent(declarations) do
    Enum.map_join(declarations, "\n", &"    #{&1}")
  end
end
