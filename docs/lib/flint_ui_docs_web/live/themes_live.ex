defmodule FlintUIDocsWeb.ThemesLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, page_title: "Themes")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.container>
      <Layouts.site_header surface="transparent" outline={false} container={false} />
      <main>
        <div
          class="fl-h-full fl-border fl-border-default fl-rounded-lg"
          style="padding: var(--fl-gutter);"
        >
          <div class="fl-grid fl-grid-cols-4">
            <.card variant="solid" shadow={false}>
              <div class="fl-stack">
                <.button>Sign in</.button>
              </div>
            </.card>
          </div>
        </div>
      </main>
    </.container>
    """
  end
end
