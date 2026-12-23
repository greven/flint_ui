defmodule FlintUI.Theme do
  @moduledoc """
  The registry of shipped theme presets.

  A preset is a **settings map**: the same shape `FlintUI.Preset` encodes into
  a preset code, holding only the fields the preset changes (the rest fall back
  to `FlintUI.Preset.defaults/0`). A preset's code is therefore just
  `FlintUI.Preset.encode/1` of its map, and selecting a preset in a builder
  means applying that map — presets and codes are one mechanism, not two.

  Settings split into three layers, and each layer has its own applier:

    * **Tokens** (fonts, colors, radius, and the style cranks — focus, focus
      color, motion, surface, type scale, elevation, palette) render to CSS —
      see `FlintUI.Theme.CSS`. The generated part selects under
      `[data-theme="<name>"]` and overrides only the tokens the settings
      change, so it composes with the light/dark `data-color-scheme` control
      and with any palette selected through `data-palette`. It carries no
      `color-scheme` and never defines a palette ramp.
    * **Document attributes** (scheme, icon set) are set on `<html>`; the
      builder also drives the crank attribute blocks (`data-focus`,
      `data-type-scale`, `data-palette`) generated from the same mappings.
    * **Component props** (size, variants, depth) have no CSS representation;
      they apply as config-based component defaults (see
      `FlintUI.Registry.Defaults`) or as builder state.

  `:default` is a selectable preset with no settings and no stylesheet: it is
  the `:root` baseline (see `tokens.css`), so selecting it means clearing
  `data-theme` on `<html>`. It is listed by `presets/0` (the UI-selectable
  list) but not by `themes/0` (the registry the generator consumes).

  `FlintUI.Generator.part_paths/0` concatenates the generated preset parts
  after `base.css`, before the component stylesheets.
  """

  @themes [
    %{
      name: :mono,
      settings: %{
        body_font: "geist",
        code_font: "geist-mono",
        primary: "neutral",
        focus_color: "primary",
        radius: "0.75rem",
        button_variant: "solid"
      }
    },
    %{
      name: :modern,
      settings: %{
        body_font: "space-grotesk",
        heading_font: "space-grotesk",
        code_font: "ibm-plex-mono",
        radius: "0rem",
        primary: "amber",
        neutral: "stone",
        focus: "outline",
        focus_color: "primary",
        motion: "reduced",
        elevation: "flat",
        button_variant: "solid",
        button_uppercase: "true",
        button_depth: "false",
        card_variant: "solid",
        card_depth: "false",
        input_variant: "outlined",
        tracking: "wide"
      }
    },
    %{
      name: :mocha,
      settings: %{
        palette: "catppuccin",
        primary: "purple",
        info: "sky",
        body_font: "figtree",
        heading_font: "figtree",
        code_font: "jetbrains-mono",
        radius: "0.75rem",
        focus_color: "primary",
        button_variant: "solid",
        input_variant: "filled"
      }
    },
    %{
      name: :paper,
      settings: %{
        primary: "red",
        neutral: "stone",
        body_font: "inter",
        heading_font: "newsreader",
        code_font: "ibm-plex-mono",
        radius: "0.375rem",
        button_variant: "solid",
        leading: "relaxed",
        focus_color: "primary",
        card_variant: "soft"
      }
    },
    %{
      name: :term,
      settings: %{
        primary: "green",
        neutral: "zinc",
        body_font: "system-mono",
        heading_font: "system-mono",
        radius: "0.125rem",
        button_variant: "subtle",
        focus: "inset",
        focus_color: "primary"
      }
    },
    %{
      name: :tide,
      settings: %{
        primary: "teal",
        surface_light: "teal",
        surface_light_strength: "soft",
        surface_dark: "teal",
        surface_dark_strength: "soft",
        type_scale: "fluid",
        body_font: "public-sans",
        heading_font: "public-sans",
        code_font: "fira-code",
        radius: "0.5rem",
        focus_color: "primary"
      }
    },
    %{
      name: :dusk,
      settings: %{
        primary: "violet",
        neutral: "mauve",
        elevation: "deep",
        background_light: "tinted",
        background_dark: "lifted",
        body_font: "bricolage-grotesque",
        heading_font: "bricolage-grotesque",
        radius: "0.5rem",
        tracking: "tight",
        focus_color: "primary"
      }
    }
  ]

  @doc "Returns every shipped theme preset."
  def themes, do: @themes

  @doc "Returns the names of the shipped theme presets."
  def names, do: Enum.map(@themes, & &1.name)

  @doc """
  Returns the settings a preset changes, as a map of preset fields, including
  its own `theme` field so the map is self-contained: `FlintUI.Preset.encode/1`
  of the result is the preset's code. Fields the preset does not mention fall
  back to `FlintUI.Preset.defaults/0`. `:default` and unknown names return an
  empty map.
  """
  def settings_for(name) do
    name = to_string(name)

    case Enum.find(@themes, &(Atom.to_string(&1.name) == name)) do
      nil -> %{}
      theme -> Map.put(Map.get(theme, :settings, %{}), :theme, name)
    end
  end

  @doc """
  Returns the selectable presets, default first.

  `:default` has no stylesheet — it is the `:root` baseline — so selecting it
  means clearing `data-theme` on `<html>`.
  """
  def presets, do: [:default | names()]
end
