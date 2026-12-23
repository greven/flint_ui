defmodule FlintUI.Registry.Defaults do
  @moduledoc """
  The config contract for component defaults.

  Generated wrappers read omitted props from

      config :flint_ui, defaults: [button_variant: "solid", size: "lg"]

  at compile time (through `Application.compile_env/3`, emitted as module
  attributes in the generated source), so changing the config recompiles the
  wrappers. Explicit props always win over these defaults.

  Keys are preset field names (see `FlintUI.Preset.prop_fields/0`); values
  must be valid for the prop they drive — boolean props take booleans, not
  the `"true"` strings preset codes encode. `mix flint.preset.import` writes
  this config from a preset code.
  """

  @doc "The preset fields imposed as config-based component defaults."
  def keys, do: FlintUI.Preset.prop_fields()
end
