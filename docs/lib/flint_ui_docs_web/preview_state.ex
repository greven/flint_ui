defmodule FlintUIDocsWeb.PreviewState do
  @moduledoc false

  # Shared preview state and events for docs pages that render `<.preview>`
  # code panels. Component pages keep their control handling next to the page;
  # templates only need code flavor switching, so they can delegate here.

  import Phoenix.Component, only: [assign: 3]

  @doc "Initializes the per-preview state map."
  def init(socket), do: assign(socket, :previews, %{})

  @doc "Handles a preview event, returning the usual LiveView event tuple."
  def handle("preview_code", %{"id" => id, "index" => index}, socket) do
    {:noreply, update(socket, id, &Map.put(&1, :code_index, String.to_integer(index)))}
  end

  def handle("preview_view", %{"id" => id, "view" => view}, socket)
      when view in ~w(code source) do
    {:noreply, update(socket, id, &Map.put(&1, :code_view, view))}
  end

  def handle(_event, _params, socket), do: {:noreply, socket}

  defp update(socket, id, fun) do
    previews = Map.update(socket.assigns.previews, id, fun.(%{}), fun)
    assign(socket, :previews, previews)
  end
end
