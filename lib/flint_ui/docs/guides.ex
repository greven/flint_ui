defmodule FlintUI.Docs.Guides do
  @moduledoc """
  Shared guide metadata for ExDoc and the docs app.

  The manifest contains navigation only. Prose stays in each guide's Markdown
  file, and renderer-specific routes are derived from these entries.
  """

  @manifest_path Path.expand("../../../guides/manifest.exs", __DIR__)
  @external_resource @manifest_path
  {manifest, _binding} = Code.eval_file(@manifest_path)
  @guides Enum.sort_by(manifest, & &1.order)

  @doc "Returns every guide in navigation order."
  def all, do: @guides

  @doc "Returns guide IDs grouped under their navigation headings."
  def groups do
    @guides
    |> Enum.map(& &1.group)
    |> Enum.uniq()
    |> Enum.map(fn group ->
      ids = for guide <- @guides, guide.group == group, do: guide.id
      {group, ids}
    end)
  end

  @doc "Finds a guide by its stable string ID."
  def fetch(id) when is_binary(id) do
    case Enum.find(@guides, &(&1.id == id)) do
      nil -> :error
      guide -> {:ok, guide}
    end
  end

  @doc "Finds a guide by a canonical source-relative Markdown path."
  def from_source(source) when is_binary(source) do
    basename = Path.basename(source)
    Enum.find(@guides, &(Path.basename(&1.source) == basename))
  end
end
