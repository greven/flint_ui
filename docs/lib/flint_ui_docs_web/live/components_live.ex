defmodule FlintUIDocsWeb.ComponentsLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  alias FlintUIDocs.Components

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     assign(socket,
       components: Components.all(),
       current_path: "/docs/components",
       page_title: "Components"
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_path={@current_path}>
      <article class="docs-content">
        <header class="docs-page-header">
          <h1>Components</h1>
          <p class="fl-text-toned">Accessible behavior, styled APIs, and theme contracts.</p>
        </header>

        <ul id="component-catalog" class="fl-stack fl-gap-md">
          <li
            :for={component <- @components}
            id={"component-#{component.id}"}
            data-component={component.id}
          >
            <.link
              navigate={Components.route(component.id)}
              class="docs-component-card fl-block fl-rounded-md fl-p-lg"
            >
              <h2 class="fl-text-xl fl-font-semibold">{component.title}</h2>
              <p class="fl-text-toned">{component.summary}</p>
            </.link>
          </li>
        </ul>
      </article>
    </Layouts.app>
    """
  end
end
