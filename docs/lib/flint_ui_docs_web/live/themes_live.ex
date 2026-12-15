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
    <Layouts.app flash={@flash}>
      <div class="fl-grid fl-grid-cols-4">
        <.card variant="solid" outline={false} shadow={false}>
          <div class="fl-stack">
            <.button>Sign in</.button>
          </div>
        </.card>

        <.card variant="solid" outline={false} shadow={false}>
          <div class="fl-stack">
            <.button>Sign in</.button>
          </div>
        </.card>

        <.card variant="solid" outline={false} shadow={false}>
          <div class="fl-stack">
            <.button>Sign in</.button>
          </div>
        </.card>

        <.card variant="solid" outline={false} shadow={false}>
          <div class="fl-stack">
            <.button>Sign in</.button>
          </div>
        </.card>

        <.card variant="solid" outline={false} shadow={false}>
          <div class="fl-stack">
            <.button>Sign in</.button>
          </div>
        </.card>
      </div>
    </Layouts.app>
    """
  end
end
