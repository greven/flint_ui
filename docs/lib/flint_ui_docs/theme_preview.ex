defmodule FlintUIDocs.ThemePreview do
  @moduledoc false

  alias FlintUI.Palette
  alias FlintUI.Palette.Tailwind
  alias FlintUI.Theme

  @defaults %{
    scheme: "system",
    theme: "default",
    icon_set: "lucide",
    radius: "0.25rem",
    primary: "blue",
    neutral: "neutral",
    success: "green",
    info: "blue",
    warning: "yellow",
    danger: "red"
  }

  @fields [
    :scheme,
    :theme,
    :icon_set,
    :radius,
    :primary,
    :neutral,
    :success,
    :info,
    :warning,
    :danger
  ]

  @color_fields [:primary, :neutral, :success, :info, :warning, :danger]
  @hue_fields [:primary, :success, :info, :warning, :danger]

  @icon_set_values ~w(lucide heroicons phosphor)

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

  def defaults, do: @defaults
  def fields, do: @fields
  def color_fields, do: @color_fields
  def hue_fields, do: @hue_fields

  def theme_options do
    Theme.presets()
    |> Enum.map(&%{value: Atom.to_string(&1), label: label(&1)})
  end

  def radius_options, do: @radius_options
  def scheme_options, do: @scheme_options

  def hue_options do
    Palette.known_hue_names()
    |> Enum.map(&%{value: &1, label: label(&1)})
  end

  def neutral_options do
    Tailwind.neutral_ramps()
    |> Enum.map(&%{value: Atom.to_string(&1), label: label(&1)})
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

  def swatch(_field, hue), do: "var(--fl-color-#{hue}-500)"

  def valid_value?(field, value) when field in @fields and is_binary(value) do
    value in values(field)
  end

  def valid_value?(_field, _value), do: false

  def neutral_tokens do
    Map.new(Tailwind.neutral_ramps(), fn ramp ->
      tokens =
        ramp
        |> Tailwind.neutral_shades()
        |> Map.new(fn {shade, value} -> {"--fl-color-gray-#{shade}", value} end)

      {Atom.to_string(ramp), tokens}
    end)
  end

  defp values(:theme), do: Enum.map(Theme.presets(), &Atom.to_string/1)
  defp values(:scheme), do: Enum.map(@scheme_options, & &1.value)
  defp values(:icon_set), do: @icon_set_values
  defp values(:radius), do: Enum.map(@radius_options, & &1.value)
  defp values(field) when field in @hue_fields, do: Palette.known_hue_names()
  defp values(:neutral), do: Enum.map(Tailwind.neutral_ramps(), &Atom.to_string/1)

  defp label(name) do
    name
    |> to_string()
    |> String.replace("_", " ")
    |> String.capitalize()
  end
end
