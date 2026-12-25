defmodule FlintUIDocsWeb.GuideLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocs.{GuideRenderer, GuideSource}
  alias FlintUIDocsWeb.Enhancement.Guides

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, guide_id: nil, enhancement_state: %{})}
  end

  @impl true
  def handle_params(_params, uri, socket) do
    %URI{path: path} = URI.parse(uri)
    {guide, markdown} = GuideSource.fetch_by_route!(path)

    enhancement_state =
      if socket.assigns.guide_id == guide.id do
        socket.assigns.enhancement_state
      else
        Guides.init(guide.id)
      end

    {:noreply,
     assign(socket,
       guide: guide,
       guide_id: guide.id,
       blocks: GuideRenderer.render(markdown),
       enhancement_state: enhancement_state,
       current_path: guide.route,
       page_title: guide.title
     )}
  end

  @impl true
  def handle_event(event, %{"example_id" => example_id} = params, socket) do
    guide_id = socket.assigns.guide.id
    enhancement_state = socket.assigns.enhancement_state

    case Guides.handle_event(
           guide_id,
           example_id,
           event,
           params,
           enhancement_state
         ) do
      {:ok, state} ->
        {:noreply,
         assign(socket, :enhancement_state, Map.put(enhancement_state, example_id, state))}

      :error ->
        {:noreply, socket}
    end
  end

  def handle_event(_event, _params, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_path={@current_path}>
      <article class="docs-content">
        <header class="docs-page-header">
          <h1>{@guide.title}</h1>
        </header>

        <div
          :for={block <- @blocks}
          id={if(block.type == :example, do: "example-#{block.id}")}
          class={if(block.type == :example, do: "docs-example")}
          data-example-id={if(block.type == :example, do: block.id)}
        >
          <.prose class="docs-markdown">{raw(block.html)}</.prose>
          <%= if block.type == :example do %>
            {Guides.render(
              @guide.id,
              block.id,
              Map.get(@enhancement_state, block.id)
            )}
          <% end %>
        </div>
      </article>
    </Layouts.app>
    """
  end
end
