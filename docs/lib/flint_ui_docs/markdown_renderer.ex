defmodule FlintUIDocs.MarkdownRenderer do
  @moduledoc false

  def render(nodes, opts \\ []) when is_list(nodes) do
    header_id_prefix = Keyword.get(opts, :header_id_prefix, "")

    MDEx.to_html!(%MDEx.Document{nodes: nodes},
      extension: [header_id_prefix: header_id_prefix],
      render: [unsafe: false],
      sanitize: sanitize_options(),
      syntax_highlight: [
        engine: :lumis,
        inline_code: false,
        opts: [formatter: :html_linked]
      ]
    )
  end

  def render_code(code, language) when is_binary(code) and is_binary(language) do
    render([%MDEx.CodeBlock{literal: code, info: language, fenced: true}])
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
