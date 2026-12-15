defmodule FlintUIDocsWeb.ThemesLive do
  @moduledoc false

  use FlintUIDocsWeb, :live_view

  defp options do
    [
      %{value: "pt", label: "Portugal", keywords: ["lisboa"]},
      %{value: "us", label: "United States"},
      %{value: "br", label: "Brazil", keywords: ["sao paulo"]},
      %{value: "jp", label: "Japan"},
      %{value: "aq", label: "Antarctica", disabled: true}
    ]
  end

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
            <div class="fl-flex fl-flex-col fl-gap-xl">
              <.card variant="solid" shadow={false}>
                <div class="fl-stack">
                  <.button>Sign in</.button>
                </div>
              </.card>

              <.card variant="solid" shadow={false}>
                <div class="fl-stack">
                  <.select
                    label="Country"
                    options={options()}
                    value="pt"
                    align_item_with_trigger
                  />
                </div>
              </.card>
            </div>
          </div>
        </div>
      </main>
    </.container>
    """
  end
end
