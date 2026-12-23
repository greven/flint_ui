defmodule FlintUI.Registry.Prop do
  @moduledoc """
  Describes an extra, presentational prop added by a generated styled component.

  Props are layered on top of the headless base component's own attributes; a
  prop never changes behavior, only how a variant resolves to classes.

  A prop can opt into a free-form value with `allow_custom: true`. The generated
  wrapper then omits `values:` from its `attr/3` declaration, so the prop accepts
  any string. `values` still lists the documented presets and keeps driving the
  theme contract; the wrapper is responsible for validating the extra values
  (see `FlintUI.Styled.Color` for `:color`). A free-form prop may default to
  `nil` when another prop supplies the fallback value.

  A prop can also accept a space-separated combination of its values with
  `multi: true` (see `multi?/1`). Its default is `false` to mean "none selected".

  `resolved` lists values the wrapper maps to another value before rendering,
  such as the toggle's `inherit`, which follows `variant`. A resolved value
  never reaches a `data-*` hook, so the theme contract does not require a
  selector for it.

  `forwarded_to` names a nested component's `data-element` when the wrapper
  renders the prop on that component instead of on its own root. The theme
  contract then checks the nested component's selectors, for example the
  indicator's badge props resolve against `[data-element="badge"]`.

  `primitive` names a shared styling primitive that owns this prop's selectors,
  such as the control's `variant` or the field's `radius`. The theme contract
  checks those selectors against the primitive's marker instead of the
  component root. A prop cannot set both `forwarded_to` and `primitive`.

  `state` names a data-state value that scopes a stateful hook, such as the
  toggle's `active_variant`, which only applies in the `on` state.

  `type` overrides the generated `attr/3` type. It is mainly for a free-form
  prop that accepts more than strings, such as a size that also takes a number.
  Without it a free-form prop is declared as `:string`.
  """

  @type t :: %__MODULE__{
          name: atom(),
          values: [term()],
          default: term(),
          doc: String.t() | nil,
          allow_custom: boolean(),
          multi: boolean(),
          resolved: [term()],
          forwarded_to: atom() | nil,
          primitive: atom() | nil,
          state: String.t() | nil,
          type: atom() | nil
        }

  @enforce_keys [:name, :values, :default]
  defstruct [
    :name,
    :values,
    :default,
    :doc,
    :forwarded_to,
    :primitive,
    :state,
    :type,
    allow_custom: false,
    multi: false,
    resolved: []
  ]

  @doc """
  Builds a prop, raising when `:default` is not one of `:values`.

  A multi prop (`multi: true`) may default to `false` to mean "none selected"
  even though `false` is not one of the documented values.
  """
  def new(fields) do
    prop = struct!(__MODULE__, fields)

    unless prop.default in prop.values or
             (prop.multi and prop.default == false) or
             (prop.allow_custom and is_nil(prop.default)) do
      raise ArgumentError,
            "prop #{inspect(prop.name)} default #{inspect(prop.default)} is not one of #{inspect(prop.values)}"
    end

    unless Enum.all?(prop.resolved, &(&1 in prop.values)) do
      raise ArgumentError,
            "prop #{inspect(prop.name)} resolves values outside its list: #{inspect(prop.resolved -- prop.values)}"
    end

    if prop.forwarded_to && prop.primitive do
      raise ArgumentError,
            "prop #{inspect(prop.name)} cannot be both forwarded and primitive-owned"
    end

    prop
  end

  @doc """
  The data attribute a styled component sets for this prop.

      iex> FlintUI.Registry.Prop.attribute(%FlintUI.Registry.Prop{name: :variant, values: [:a], default: :a})
      "data-variant"
  """
  def attribute(%__MODULE__{name: name}) do
    "data-" <> (name |> to_string() |> String.replace("_", "-"))
  end

  @doc """
  Whether the prop is an on/off boolean (`values: [true, false]`).

  Boolean props are declared as `:boolean` attributes. Their data hook is
  present when the prop is `true` and absent when it is `false`, so read it with
  `[data-hook]` or `:not([data-hook])` rather than a string value.

      iex> FlintUI.Registry.Prop.boolean?(%FlintUI.Registry.Prop{name: :depth, values: [true, false], default: true})
      true
  """
  def boolean?(%__MODULE__{values: values}), do: values == [true, false]

  @doc """
  Whether the prop accepts a space-separated combination of its values.

  A multi prop is declared as `:any` so a bare attribute (`inset`), a single
  value (`inset="top"`), and a combination (`inset="top bottom"`) all work.
  `false` (or `nil`) means no value is selected. Boolean props are not multi.

      iex> FlintUI.Registry.Prop.multi?(%FlintUI.Registry.Prop{name: :inset, values: ["top"], default: false, multi: true})
      true
  """
  def multi?(%__MODULE__{multi: multi}), do: multi
end
