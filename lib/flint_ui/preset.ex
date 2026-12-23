defmodule FlintUI.Preset do
  @moduledoc """
  Encodes theme builder settings as a short, self-contained preset code.

  The code is a version prefix followed by a base62 integer. Each field's
  selected value is packed into that integer at a fixed bit offset, so codes
  do not depend on shared storage or a server lookup.

  The value order is part of the format. Append new values to a field and add
  new fields at the end; never reorder an existing list or field.
  """

  import Bitwise

  alias FlintUI.Palette
  alias FlintUI.Palette.Tailwind
  alias FlintUI.Theme

  # "d": surface split into per-scheme light/dark color and strength fields,
  # shifting every later field offset.
  @version "d"
  @max_code_length 20
  @base62 ~c"0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
  @hues Palette.hue_names()
  # The neutral ink is a valid choice for every hue role; appended last so
  # existing preset codes keep their meaning.
  @neutral_ink "neutral"
  @text_fonts ~w(system inter geist instrument-sans public-sans dm-sans figtree ibm-plex-sans space-grotesk bricolage-grotesque fraunces newsreader system-mono)

  @fields [
    %{key: :scheme, values: ~w(system light dark), bits: 2},
    %{key: :theme, values: Enum.map(Theme.presets(), &Atom.to_string/1), bits: 3},
    %{key: :icon_set, values: ~w(lucide heroicons phosphor), bits: 2},
    %{
      key: :radius,
      values: ~w(0.25rem 0rem 0.125rem 0.375rem 0.5rem 0.625rem 0.75rem),
      bits: 3
    },
    %{key: :size, values: ~w(md xs sm lg xl), bits: 3},
    %{
      key: :button_variant,
      values: ~w(surface solid soft subtle outline ghost link),
      bits: 3
    },
    %{key: :button_depth, values: ~w(true false), bits: 1},
    %{key: :card_variant, values: ~w(solid soft strong ghost), bits: 2},
    %{key: :card_depth, values: ~w(true false), bits: 1},
    %{key: :input_variant, values: ~w(surface filled outlined), bits: 2},
    %{key: :primary, values: Enum.uniq(["blue" | @hues] ++ [@neutral_ink]), bits: 5},
    %{
      key: :neutral,
      values: Enum.map(Tailwind.neutral_ramps(), &Atom.to_string/1),
      bits: 4
    },
    %{key: :success, values: Enum.uniq(["green" | @hues] ++ [@neutral_ink]), bits: 5},
    %{key: :info, values: Enum.uniq(["blue" | @hues] ++ [@neutral_ink]), bits: 5},
    %{key: :warning, values: Enum.uniq(["yellow" | @hues] ++ [@neutral_ink]), bits: 5},
    %{key: :danger, values: Enum.uniq(["red" | @hues] ++ [@neutral_ink]), bits: 5},
    %{key: :body_font, values: @text_fonts, bits: 4},
    %{key: :heading_font, values: @text_fonts, bits: 4},
    %{
      key: :code_font,
      values: ~w(system-mono jetbrains-mono geist-mono ibm-plex-mono fira-code),
      bits: 3
    },
    %{key: :focus, values: ~w(ring outline inset), bits: 2},
    %{
      key: :focus_color,
      values: Enum.uniq(["blue" | @hues] ++ [@neutral_ink, "primary"]),
      bits: 5
    },
    %{key: :motion, values: ~w(full reduced none), bits: 2},
    %{key: :surface_light, values: Enum.uniq([@neutral_ink | @hues -- ["gray"]]), bits: 5},
    %{key: :surface_light_strength, values: ~w(standard soft subtle), bits: 2},
    %{key: :surface_dark, values: Enum.uniq([@neutral_ink | @hues -- ["gray"]]), bits: 5},
    %{key: :surface_dark_strength, values: ~w(standard soft subtle), bits: 2},
    %{key: :type_scale, values: ~w(static fluid), bits: 1},
    %{key: :elevation, values: ~w(standard flat deep), bits: 2},
    %{
      key: :palette,
      values: Enum.map(Palette.palettes(), &(&1.name |> Atom.to_string())),
      bits: 3
    },
    %{key: :background_light, values: ~w(standard tinted deep), bits: 2},
    %{key: :background_dark, values: ~w(standard lifted bright), bits: 2},
    %{key: :font_size, values: ~w(standard compact large), bits: 2},
    %{key: :tracking, values: ~w(standard tight wide), bits: 2},
    %{key: :leading, values: ~w(standard tight relaxed), bits: 2},
    %{key: :button_uppercase, values: ~w(false true), bits: 1}
  ]

  @values Map.new(@fields, &{&1.key, &1.values})
  @defaults Map.new(@fields, &{&1.key, hd(&1.values)})

  # Fields with no CSS representation: they apply as config-based component
  # defaults (see `FlintUI.Registry.Defaults`) or as builder state.
  @prop_fields [
    :size,
    :button_variant,
    :button_depth,
    :button_uppercase,
    :card_variant,
    :card_depth,
    :input_variant
  ]

  @type t :: %{optional(atom()) => String.t()}

  @doc "The default settings, where every field is the first value in its list."
  @spec defaults() :: t()
  def defaults, do: @defaults

  @doc "The longest code `decode/1` accepts, version prefix included."
  @spec max_code_length() :: pos_integer()
  def max_code_length, do: @max_code_length

  @doc "The preset fields imposed as config-based component defaults."
  @spec prop_fields() :: [atom()]
  def prop_fields, do: @prop_fields

  @doc "The accepted values for a field."
  @spec values(atom()) :: [String.t()] | nil
  def values(field), do: Map.get(@values, field)

  @doc "Whether a field accepts a value."
  @spec valid_value?(atom(), term()) :: boolean()
  def valid_value?(field, value) when is_atom(field) and is_binary(value) do
    value in Map.get(@values, field, [])
  end

  def valid_value?(_field, _value), do: false

  @doc false
  def fields, do: @fields

  @doc "The field names, value lists, and bit widths the browser codec needs."
  @spec schema() :: map()
  def schema do
    %{
      version: @version,
      fields:
        Enum.map(@fields, fn field ->
          %{key: Atom.to_string(field.key), values: field.values, bits: field.bits}
        end)
    }
  end

  @doc "Encodes settings into a short preset code."
  @spec encode(t()) :: String.t()
  def encode(settings) when is_map(settings) do
    settings = Map.merge(@defaults, settings)

    {bits, _offset} =
      Enum.reduce(@fields, {0, 0}, fn field, {bits, offset} ->
        index = Enum.find_index(field.values, &(&1 == Map.get(settings, field.key))) || 0
        {bits ||| index <<< offset, offset + field.bits}
      end)

    @version <> base62(bits)
  end

  @doc "Decodes a preset code, returning `nil` for a malformed or incompatible code."
  @spec decode(String.t()) :: t() | nil
  def decode(code) when is_binary(code) do
    if byte_size(code) > 1 and byte_size(code) <= @max_code_length and
         String.starts_with?(code, @version) do
      rest = binary_part(code, 1, byte_size(code) - 1)

      with {:ok, bits} <- from_base62(rest),
           {settings, leftover} <- unpack(bits),
           true <- leftover == 0 do
        settings
      else
        _ -> nil
      end
    end
  end

  def decode(_code), do: nil

  defp unpack(bits) do
    Enum.reduce(@fields, {%{}, bits}, fn field, {settings, bits} ->
      mask = (1 <<< field.bits) - 1
      index = bits &&& mask
      value = Enum.at(field.values, index, hd(field.values))
      {Map.put(settings, field.key, value), bits >>> field.bits}
    end)
  end

  defp base62(0), do: "0"
  defp base62(number), do: base62(number, [])

  defp base62(0, digits), do: List.to_string(digits)

  defp base62(number, digits) do
    base62(div(number, 62), [Enum.at(@base62, rem(number, 62)) | digits])
  end

  defp from_base62(digits) do
    digits
    |> String.to_charlist()
    |> Enum.reduce_while({:ok, 0}, fn character, {:ok, number} ->
      case base62_digit(character) do
        nil -> {:halt, :error}
        digit -> {:cont, {:ok, number * 62 + digit}}
      end
    end)
  end

  defp base62_digit(character) when character in ?0..?9, do: character - ?0
  defp base62_digit(character) when character in ?A..?Z, do: character - ?A + 10
  defp base62_digit(character) when character in ?a..?z, do: character - ?a + 36
  defp base62_digit(_character), do: nil
end
