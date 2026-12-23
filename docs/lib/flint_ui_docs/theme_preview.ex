defmodule FlintUIDocs.ThemePreview do
  @moduledoc false

  alias FlintUI.Fonts
  alias FlintUI.Palette.Tailwind
  alias FlintUI.Preset
  alias FlintUI.Theme

  @fields Preset.fields() |> Enum.map(& &1.key)

  @color_fields [:primary, :neutral, :success, :info, :warning, :danger]
  @hue_fields [:primary, :success, :info, :warning, :danger]

  @size_values ~w(xs sm md lg xl)
  @button_variant_values ~w(solid soft subtle surface outline ghost link)
  @card_variant_values ~w(solid soft strong ghost)
  @input_variant_values ~w(surface filled outlined)

  @radius_options [
    %{value: "0rem", label: "0rem"},
    %{value: "0.125rem", label: "0.125rem"},
    %{value: "0.25rem", label: "0.25rem"},
    %{value: "0.375rem", label: "0.375rem"},
    %{value: "0.5rem", label: "0.5rem"},
    %{value: "0.625rem", label: "0.625rem"},
    %{value: "0.75rem", label: "0.75rem"}
  ]

  @scheme_options [
    %{value: "light", label: "Light", icon: :light},
    %{value: "dark", label: "Dark", icon: :dark},
    %{value: "system", label: "System", icon: :system}
  ]

  def defaults, do: Preset.defaults()
  def fields, do: @fields
  def color_fields, do: @color_fields
  def hue_fields, do: @hue_fields

  def theme_options do
    {default, rest} = Enum.split_with(Theme.presets(), &(&1 == :default))

    (default ++ Enum.sort_by(rest, &label/1))
    |> Enum.map(&%{value: Atom.to_string(&1), label: label(&1)})
  end

  @doc "The complete settings applying a preset: its changes over the defaults."
  def theme_settings(name), do: Map.merge(Preset.defaults(), Theme.settings_for(name))

  @doc "Every selectable preset's complete settings, keyed by name, for the client hook."
  def theme_presets do
    Map.new(Theme.presets(), fn name ->
      {Atom.to_string(name), theme_settings(name)}
    end)
  end

  def radius_options, do: @radius_options
  def scheme_options, do: @scheme_options

  def size_options do
    Enum.map(@size_values, &%{value: &1, label: String.upcase(&1)})
  end

  def button_variant_options, do: variant_options(@button_variant_values)
  def card_variant_options, do: variant_options(@card_variant_values)
  def input_variant_options, do: variant_options(@input_variant_values)
  def body_font_options, do: Fonts.options(:body)
  def heading_font_options, do: Fonts.options(:heading)
  def code_font_options, do: Fonts.options(:code)
  def font_catalog, do: Fonts.client_catalog()

  def body_font_label(value) do
    body_font_options()
    |> Enum.find_value(value, fn option -> option.value == value && option.label end)
  end

  def depth_options, do: [%{value: "true", label: "On"}, %{value: "false", label: "Off"}]

  @doc "Options for any preset field, labeled from its values."
  def field_options(field) do
    Enum.map(Preset.values(field), &%{value: &1, label: label(&1)})
  end

  def hue_options do
    Preset.values(:primary)
    |> Enum.map(&%{value: &1, label: label(&1)})
  end

  def neutral_options do
    Preset.values(:neutral)
    |> Enum.map(&%{value: &1, label: label(&1)})
  end

  def color_groups do
    Enum.map(@color_fields, fn field ->
      %{field: field, label: label(field), options: color_options(field)}
    end)
  end

  def color_options(:neutral), do: neutral_options()
  def color_options(field) when field in @hue_fields, do: hue_options()

  def swatch(:neutral, value) do
    with ramp when not is_nil(ramp) <-
           Enum.find(Tailwind.neutral_ramps(), &(Atom.to_string(&1) == value)),
         shades <- Tailwind.neutral_shades(ramp) do
      shades[500]
    end
  end

  def swatch(_field, "neutral"), do: "var(--fl-color-neutral)"
  def swatch(_field, hue), do: "var(--fl-color-#{hue}-500)"

  def valid_value?(field, value), do: Preset.valid_value?(field, value)

  def settings_from_params(params) when is_map(params) do
    Enum.reduce(@fields, %{}, fn field, acc ->
      value = Map.get(params, Atom.to_string(field))

      if valid_value?(field, value), do: Map.put(acc, field, value), else: acc
    end)
  end

  def from_params(params, base \\ defaults()),
    do: Map.merge(base, settings_from_params(params))

  def from_preset(code) when is_binary(code), do: Preset.decode(code) || %{}
  def from_preset(_code), do: %{}

  def neutral_tokens do
    Map.new(Tailwind.neutral_ramps(), fn ramp ->
      tokens =
        ramp
        |> Tailwind.neutral_shades()
        |> Map.new(fn {shade, value} -> {"--fl-color-gray-#{shade}", value} end)

      {Atom.to_string(ramp), tokens}
    end)
  end

  defp variant_options(values), do: Enum.map(values, &%{value: &1, label: label(&1)})

  defp label(name) do
    name
    |> to_string()
    |> String.replace("_", " ")
    |> String.capitalize()
  end
end
