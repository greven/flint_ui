defmodule FlintUIDocsWeb.GuideLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocs.{GuideRenderer, GuideSource}

  @impl true
  def mount(_params, _session, socket), do: {:ok, assign(socket, :count, 0)}

  @impl true
  def handle_params(_params, uri, socket) do
    %URI{path: path} = URI.parse(uri)
    {guide, markdown} = GuideSource.fetch_by_route!(path)

    {:noreply,
     assign(socket,
       guide: guide,
       blocks: GuideRenderer.render(markdown),
       current_path: guide.route,
       page_title: guide.title
     )}
  end

  @impl true
  def handle_event("increment", _params, socket) do
    {:noreply, update(socket, :count, &(&1 + 1))}
  end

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
          class="docs-markdown"
          data-example-id={if(block.type == :example, do: block.id)}
        >
          {raw(block.html)}
          <%= if block.type == :example do %>
            <.guide_example guide_id={@guide.id} example_id={block.id} count={@count} />
          <% end %>
        </div>
      </article>
    </Layouts.app>
    """
  end

  attr :guide_id, :string, required: true
  attr :example_id, :string, required: true
  attr :count, :integer, required: true

  defp guide_example(assigns) do
    ~H"""
    <%= if @guide_id == "quickstart" and @example_id == "counter-basic" do %>
      <div
        id="counter-demo"
        class="docs-live-example fl-cluster fl-items-center fl-justify-between fl-gap-md"
        data-live-example="counter-basic"
      >
        <p id="counter-value" role="status">Count: {@count}</p>
        <.button id="counter-increment" phx-click="increment">Increment</.button>
      </div>
    <% end %>
    """
  end
end
