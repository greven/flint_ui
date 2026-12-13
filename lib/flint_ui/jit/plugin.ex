defmodule FlintUI.JIT.Plugin do
  @moduledoc """
  Behaviour for JIT stylesheet plugins.

  A plugin contributes structured CSS rules in one of the stylesheet layers.
  The JIT owns source scanning, variant composition, ordering, escaping, and
  delivery; plugins only extract their own tokens and resolve them to rules.

  A rule is a map:

      %{
        selector: ".fl-flex",
        declarations: [{"display", "flex"}],
        media: nil
      }

  `media` is optional and may be a media query string such as
  `"(min-width: 48rem)"`.

  ## Example

      defmodule MyApp.JIT.Badge do
        @behaviour FlintUI.JIT.Plugin

        @impl true
        def layer, do: :utilities

        @impl true
        def extract(source) do
          Regex.scan(~r/(?:(?:[a-z0-9-]+):)*badge-[a-z0-9-]+/, source,
            capture: :first
          )
          |> List.flatten()
        end

        @impl true
        def resolve("badge-hot"), do: rule(".badge-hot", "background", "tomato")
        def resolve(_), do: nil

        @impl true
        def all, do: [rule(".badge-hot", "background", "tomato")]

        @impl true
        def cache_key, do: :v1

        @impl true
        def include_mode, do: :scan

        defp rule(selector, property, value) do
          %{selector: selector, declarations: [{property, value}], media: nil}
        end
      end

  Register it with `config :flint_ui, :jit, plugins: [..., MyApp.JIT.Badge]`.
  Variants are core-owned; a plugin resolves only the base token.
  """

  @type rule :: %{
          required(:selector) => String.t(),
          required(:declarations) => [{String.t(), String.t()}],
          optional(:media) => String.t() | nil
        }

  @callback layer() :: :components | :utilities
  @callback extract(source :: String.t()) :: [String.t()]
  @callback resolve(base_token :: String.t()) :: rule | [rule] | nil
  @callback all() :: [rule]
  @callback cache_key() :: term
  @callback include_mode() :: :scan | :always

  @optional_callbacks extract: 1
end
