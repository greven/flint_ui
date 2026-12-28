defmodule FlintUI.JIT.Plugins.Utilities do
  @moduledoc false
  @behaviour FlintUI.JIT.Plugin

  alias FlintUI.JIT.Variants
  alias FlintUI.Utilities

  @token ~r/(?<![a-zA-Z0-9_-])(?:(?:[a-z0-9-]+(?:=[a-z0-9_-]+)?):)*-?fl-[a-z0-9-\/]+!?/

  @impl true
  def layer, do: :utilities

  @impl true
  def include_mode, do: :scan

  @impl true
  def extract(source) do
    @token
    |> Regex.scan(source)
    |> Enum.map(&hd/1)
    |> Enum.reject(fn token -> String.starts_with?(Variants.base(token), "fl-icon-") end)
  end

  @impl true
  def resolve(base) do
    if String.starts_with?(base, "fl-icon-"), do: nil, else: Utilities.rules_for(base)
  end

  @impl true
  def all, do: Utilities.all_rules()

  @impl true
  def cache_key, do: :erlang.phash2(Utilities.all_rules())
end
