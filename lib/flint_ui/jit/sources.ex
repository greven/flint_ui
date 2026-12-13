defmodule FlintUI.JIT.Sources do
  @moduledoc false

  @extensions ~w(ex exs heex eex leex)
  @skip ~w(deps/ _build/ node_modules/ priv/static/)

  def read(sources) do
    sources
    |> expand()
    |> Enum.map(fn path ->
      %{path: path, content: File.read!(path), stat: stat(path)}
    end)
  end

  def fingerprint(sources, plugin_keys \\ []) do
    files =
      sources
      |> expand()
      |> Enum.map(fn path ->
        content =
          case File.read(path) do
            {:ok, content} -> content
            _ -> nil
          end

        {path, stat(path), :erlang.phash2(content)}
      end)

    :erlang.phash2({files, plugin_keys})
  end

  def expand(sources) when is_list(sources),
    do: sources |> Enum.flat_map(&expand/1) |> Enum.uniq()

  def expand(source) when is_binary(source) do
    cond do
      glob?(source) ->
        Path.wildcard(source)

      File.dir?(source) ->
        Path.wildcard(Path.join(source, "**/*.{#{Enum.join(@extensions, ",")}}"))

      File.regular?(source) ->
        [source]

      true ->
        []
    end
    |> Enum.reject(&skip?/1)
    |> Enum.sort()
  end

  defp glob?(source), do: String.contains?(source, ["*", "?", "{", "["])

  defp skip?(path), do: Enum.any?(@skip, &String.contains?(path, &1))

  defp stat(path) do
    case File.stat(path) do
      {:ok, stat} -> {stat.mtime, stat.size}
      _ -> nil
    end
  end
end
