defmodule FlintUI.JIT.Plugins.SemanticIcons do
  @moduledoc false
  @behaviour FlintUI.JIT.Plugin

  alias FlintUI.{Icons, JIT.CSS}

  @token ~r/(?<![a-zA-Z0-9_-])(?:(?:[a-z0-9-]+(?:=[a-z0-9_-]+)?):)*fl-icon-[a-z0-9-]+/

  @impl true
  def layer, do: :components

  @impl true
  def include_mode, do: :always

  @impl true
  def extract(source) do
    @token |> Regex.scan(source) |> Enum.map(&hd/1)
  end

  @impl true
  def resolve("fl-icon-" <> _ = _base), do: all()
  def resolve(_base), do: nil

  @impl true
  def all do
    case Icons.generate_semantic_css() do
      "" -> []
      css -> CSS.parse(css)
    end
  rescue
    _ -> []
  end

  @impl true
  def cache_key do
    sets = Icons.installed_semantic_sets()

    stats =
      Enum.map(sets, fn set ->
        dir = Icons.semantic_dir(set)

        case File.stat(dir) do
          {:ok, stat} -> {set, stat.mtime, stat.size}
          _ -> {set, nil}
        end
      end)

    {sets, stats}
  rescue
    _ -> {[], []}
  end
end
