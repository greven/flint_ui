defmodule FlintUIDocsWeb.ComponentLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocs.{Components, GuideRenderer}
  alias FlintUIDocsWeb.ComponentReference

  @impl true
  def handle_params(_params, uri, socket) do
    %URI{path: path} = URI.parse(uri)
    document = Components.fetch_by_route!(path)

    {:noreply,
     assign(socket,
       document: document,
       prose: prose_blocks(document),
       current_path: Components.route(document.id),
       page_title: document.title
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_path={@current_path}>
      <article class="docs-content" data-component-document={@document.id}>
        <header class="docs-page-header">
          <h1>{@document.title}</h1>
          <p class="fl-text-toned">{@document.summary}</p>
        </header>

        <ComponentReference.relations relations={@document.relations} />

        <div :for={block <- @prose} class="docs-markdown">
          {raw(block.html)}
        </div>

        <ComponentReference.reference document={@document} />
      </article>
    </Layouts.app>
    """
  end

  defp prose_blocks(document) do
    intro = GuideRenderer.render(document.prose.intro, header_id_prefix: "module-")

    sections =
      Enum.flat_map(document.prose.sections, fn section ->
        markdown = "## #{section.title}\n\n#{section.body}"
        GuideRenderer.render(markdown, header_id_prefix: "module-")
      end)

    intro ++ sections
  end
end
