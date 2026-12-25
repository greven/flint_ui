defmodule FlintUIDocs.GuideSource do
  @moduledoc false

  alias FlintUI.Docs.Guides

  @root Path.expand("../../..", __DIR__)

  for guide <- Guides.all() do
    @external_resource Path.join(@root, guide.source)
  end

  @documents Map.new(Guides.all(), fn guide ->
               markdown = @root |> Path.join(guide.source) |> File.read!()
               {guide.id, {guide, markdown}}
             end)
  @routes Map.new(@documents, fn {_id, {guide, _markdown}} -> {guide.route, guide.id} end)

  def fetch!(id) when is_binary(id) do
    case Map.fetch(@documents, id) do
      {:ok, document} -> document
      :error -> raise ArgumentError, "unknown guide: #{inspect(id)}"
    end
  end

  def fetch_by_route!(route) when is_binary(route) do
    case Map.fetch(@routes, route) do
      {:ok, id} -> fetch!(id)
      :error -> raise ArgumentError, "unknown guide route: #{inspect(route)}"
    end
  end

  def source_path(guide), do: Path.join(@root, guide.source)
end
