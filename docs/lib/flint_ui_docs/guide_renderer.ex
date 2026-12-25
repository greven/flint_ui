defmodule FlintUIDocs.GuideRenderer do
  @moduledoc false

  alias FlintUI.Docs.Links

  @marker ~r/\A\s*<!--\s*flint:example\s+id="([^"]+)"\s*-->\s*\z/
  @marker_id ~r/^[a-z0-9]+(?:-[a-z0-9]+)*$/

  def render(markdown, opts \\ []) when is_binary(markdown) do
    document = MDEx.parse_document!(markdown)
    document = MDEx.traverse_and_update(document, &resolve_link/1)
    header_id_prefix = Keyword.get(opts, :header_id_prefix, "")

    document.nodes
    |> Enum.reject(&match?(%MDEx.Heading{level: 1}, &1))
    |> chunk_nodes()
    |> Enum.map(&render_chunk(&1, header_id_prefix))
  end

  defp resolve_link(%MDEx.Link{url: url} = node) do
    case Links.resolve(url, :docs_app) do
      {:ok, resolved} -> %{node | url: resolved}
      :error -> node
    end
  end

  defp resolve_link(node), do: node

  defp chunk_nodes(nodes), do: do_chunk(nodes, nil, [], [])

  defp do_chunk([], nil, current, acc) do
    current |> flush_markdown(acc) |> Enum.reverse()
  end

  defp do_chunk([], id, _current, _acc), do: raise_marker(id)

  defp do_chunk([%MDEx.HtmlBlock{literal: literal} = node | rest], pending, current, acc) do
    case example_id(literal) do
      {:ok, id} when is_nil(pending) ->
        do_chunk(rest, id, current, acc)

      {:ok, id} ->
        raise ArgumentError,
              "example marker #{inspect(id)} follows an unclosed marker #{inspect(pending)}"

      :error when is_nil(pending) ->
        do_chunk(rest, nil, [node | current], acc)

      :error ->
        raise_marker(pending)
    end
  end

  defp do_chunk([%MDEx.CodeBlock{fenced: true} = node | rest], id, current, acc)
       when is_binary(id) do
    acc = flush_markdown(current, acc)
    do_chunk(rest, nil, [], [%{type: :example, id: id, nodes: [node]} | acc])
  end

  defp do_chunk([_node | _rest], id, _current, _acc) when is_binary(id), do: raise_marker(id)

  defp do_chunk([node | rest], nil, current, acc), do: do_chunk(rest, nil, [node | current], acc)

  defp example_id(literal) do
    case Regex.run(@marker, literal, capture: :all_but_first) do
      [id] ->
        if String.match?(id, @marker_id) do
          {:ok, id}
        else
          raise ArgumentError, "invalid example marker ID: #{inspect(id)}"
        end

      nil ->
        :error
    end
  end

  defp raise_marker(id) do
    raise ArgumentError,
          "example marker #{inspect(id)} must be followed immediately by a fenced code block"
  end

  defp flush_markdown([], acc), do: acc

  defp flush_markdown(nodes, acc) do
    [%{type: :markdown, nodes: Enum.reverse(nodes)} | acc]
  end

  defp render_chunk(%{type: :markdown, nodes: nodes}, header_id_prefix) do
    %{type: :markdown, html: render_nodes(nodes, header_id_prefix)}
  end

  defp render_chunk(%{type: :example, id: id, nodes: nodes}, header_id_prefix) do
    %{type: :example, id: id, html: render_nodes(nodes, header_id_prefix)}
  end

  defp render_nodes(nodes, header_id_prefix) do
    MDEx.to_html!(%MDEx.Document{nodes: nodes},
      extension: [header_id_prefix: header_id_prefix],
      render: [unsafe: false],
      sanitize: sanitize_options()
    )
  end

  defp sanitize_options do
    options = MDEx.Document.default_sanitize_options()

    tag_attributes =
      Enum.reduce(~w(h1 h2 h3 h4 h5 h6), options[:tag_attributes], fn tag, attributes ->
        Map.update(attributes, tag, ["id"], &Enum.uniq(["id" | &1]))
      end)

    Keyword.put(options, :tag_attributes, tag_attributes)
  end
end
