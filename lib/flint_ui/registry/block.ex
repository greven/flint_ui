defmodule FlintUI.Registry.Block do
  @moduledoc """
  A repetitive CSS block family generated from a prop's values.

  Primitives (and later component entries) declare the blocks their stylesheet
  would otherwise hand-write per prop value — the size and radius scales are
  the common case. The renderer (`FlintUI.CSSBlocks`) instantiates every rule
  template once per value and splices the result into the stylesheet at its
  `flint:blocks` marker, so the cascade position stays exactly where the
  hand-written rules used to sit.

  Rule templates use `{value}` as the placeholder for the current value and
  `{marker}` for the owner's marker attribute, in both the selector and the
  declaration values. A selector can be a string or a list of segments; list
  segments are trimmed and joined with one space before rendering, so long
  selectors can be split across source lines without embedding newlines in the
  generated CSS. `overrides` replaces or adds declarations for specific
  values, for scales that are not uniform (the field's text size step, or
  `radius="none"` mapping to `0`); an override value of `nil` omits the
  declaration for that value.

  `label` names the block when its stylesheet carries several `flint:blocks`
  markers; an unlabeled block renders at the unnamed marker.

  `media` maps a value to a media condition, wrapping that value's rules in
  `@media (condition)` — the responsive scales wrap each breakpoint's rules
  this way. `reverse` renders the value groups in reverse order, for scales
  whose source lists the largest breakpoint first.

  Beyond `{value}` and `{marker}`, selectors may use `{values_from}`, which
  expands to the attribute selectors of every value from the current one to
  the end of the scale (`:is({values_from})` targets a cumulative range).
  A rule with `cumulative: true` instead repeats its whole selector once per
  remaining value, joined by commas. Rule-level `overrides` apply after the
  block's own, for declarations that only some values drop.
  """

  @enforce_keys [:prop, :values, :rules]
  defstruct [:prop, :values, :rules, :label, media: %{}, reverse: false, overrides: %{}]

  @type selector :: String.t() | [String.t()]

  @typedoc "One rule template: a selector and its declarations, both templated."
  @type rule :: %{
          required(:selector) => selector(),
          required(:declarations) => [{String.t(), String.t()}],
          optional(:cumulative) => boolean(),
          optional(:overrides) => %{optional(String.t()) => [{String.t(), String.t() | nil}]}
        }

  @type t :: %__MODULE__{
          prop: atom(),
          values: [String.t()],
          rules: [rule()],
          label: String.t() | nil,
          media: %{optional(String.t()) => String.t()},
          reverse: boolean(),
          overrides: %{optional(String.t()) => [{String.t(), String.t() | nil}]}
        }

  @doc "Builds a block spec, raising on malformed rules."
  def new(fields) do
    block = struct!(__MODULE__, fields)

    Enum.each(block.rules, fn rule ->
      unless valid_selector?(rule[:selector]) and is_list(rule[:declarations]) do
        raise ArgumentError,
              "block rules need a :selector string or non-empty list of strings, and :declarations, got: #{inspect(rule)}"
      end
    end)

    block
  end

  defp valid_selector?(selector) when is_binary(selector), do: true

  defp valid_selector?(selector) when is_list(selector) do
    selector != [] and
      Enum.all?(selector, &(is_binary(&1) and String.trim(&1) != ""))
  end

  defp valid_selector?(_selector), do: false

  @doc "The control size scale: composition vars resolved from the control size tokens."
  def control_size do
    new(
      prop: :size,
      values: ~w(xs sm md lg xl),
      rules: [
        %{
          selector: ~s([{marker}][data-size="{value}"]),
          declarations: [
            {"--_height", "var(--fl-control-height-{value})"},
            {"--_padding-inline", "var(--fl-control-padding-x-{value})"},
            {"--_gap", "var(--fl-control-gap-{value})"},
            {"--_font-size", "var(--fl-control-font-size-{value})"},
            {"--_line-height", "var(--fl-control-line-height-{value})"},
            {"--fl-icon-size", "var(--fl-control-icon-{value})"},
            {"--_inset-inline", "calc(-1 * (var(--fl-control-padding-x-{value}) + 1px))"},
            {"--_inset-block",
             "calc(-1 * ((var(--fl-control-height-{value}) - var(--fl-control-line-height-{value})) / 2))"},
            {"--_inset-square-inline",
             "calc(-1 * ((var(--fl-control-height-{value}) - var(--fl-control-icon-{value})) / 2))"}
          ]
        }
      ]
    )
  end

  @doc "The shared radius scale. `none` maps to `0`; steps the root default already covers need no rule."
  def radius(target_var \\ "--fl-control-radius", values \\ ~w(none xs sm lg xl), opts \\ []) do
    selector = Keyword.get(opts, :selector, ~s([{marker}][data-radius="{value}"]))

    new(
      prop: :radius,
      values: values,
      rules: [
        %{
          selector: selector,
          declarations: [{target_var, "var(--fl-radius-{value})"}]
        }
      ],
      overrides: %{"none" => [{target_var, "0"}]}
    )
  end

  @doc "The shared gap scale: a spacing token per value, with the zero value mapping to a literal."
  def gap_scale(target_var, values, opts \\ []) do
    selector = Keyword.get(opts, :selector, ~s([{marker}][data-gap="{value}"]))
    zero_value = Keyword.get(opts, :zero_value, "0")
    zero = Keyword.get(opts, :zero, "0")

    new(
      prop: :gap,
      values: values,
      label: Keyword.get(opts, :label),
      rules: [%{selector: selector, declarations: [{target_var, "var(--fl-spacing-{value})"}]}],
      overrides: %{zero_value => [{target_var, zero}]}
    )
  end

  @doc "The field size scale: text step, control font, and box metrics per size."
  def field_size do
    new(
      prop: :size,
      values: ~w(xs sm md lg xl),
      rules: [
        %{
          selector: ~s([{marker}][data-size="{value}"]),
          declarations: [
            {"--fl-field-text-size", "var(--fl-font-size-{value})"},
            {"font-size", "var(--fl-control-font-size-{value})"},
            {"line-height", "var(--fl-control-line-height-{value})"}
          ]
        },
        %{
          selector: ~s([{marker}][data-size="{value}"] [data-field-control]),
          declarations: [
            {"min-block-size", "var(--fl-control-height-{value})"},
            {"padding-inline", "var(--fl-field-padding-x-{value})"}
          ]
        }
      ],
      overrides: %{
        "sm" => [{"--fl-field-text-size", "var(--fl-font-size-xs)"}],
        "md" => [{"--fl-field-text-size", "var(--fl-font-size-sm)"}],
        "lg" => [{"--fl-field-text-size", "var(--fl-font-size-sm)"}],
        "xl" => [{"--fl-field-text-size", "var(--fl-font-size-md)"}]
      }
    )
  end

  @doc "The calendar size scale: cell, font, and weekday steps per size."
  def calendar_size(opts \\ []) do
    selector = Keyword.get(opts, :selector, ~s([{marker}][data-size="{value}"]))

    new(
      prop: :size,
      values: ~w(xs sm md lg xl),
      label: Keyword.get(opts, :label),
      rules: [
        %{
          selector: selector,
          declarations: [
            {"--_fl-calendar-cell", "var(--fl-control-height-{value})"},
            {"--_fl-calendar-font-size", "var(--fl-font-size-{value})"},
            {"--_fl-calendar-line-height", "var(--fl-line-height-{value})"},
            {"--_fl-calendar-weekday-size", "var(--fl-font-size-{value})"}
          ]
        }
      ],
      overrides: %{
        "xs" => [{"--_fl-calendar-weekday-size", "calc(var(--fl-font-size-xs) * 0.9)"}],
        "sm" => [{"--_fl-calendar-weekday-size", nil}],
        "md" => [
          {"--_fl-calendar-font-size", "var(--fl-font-size-sm)"},
          {"--_fl-calendar-line-height", "var(--fl-line-height-sm)"},
          {"--_fl-calendar-weekday-size", nil}
        ],
        "lg" => [
          {"--_fl-calendar-font-size", "var(--fl-font-size-md)"},
          {"--_fl-calendar-line-height", "var(--fl-line-height-md)"},
          {"--_fl-calendar-weekday-size", "var(--fl-font-size-sm)"}
        ],
        "xl" => [
          {"--_fl-calendar-font-size", "var(--fl-font-size-lg)"},
          {"--_fl-calendar-line-height", "var(--fl-line-height-lg)"},
          {"--_fl-calendar-weekday-size", "var(--fl-font-size-sm)"}
        ]
      }
    )
  end
end
