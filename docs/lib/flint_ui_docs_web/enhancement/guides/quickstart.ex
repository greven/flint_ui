defmodule FlintUIDocsWeb.Enhancement.Guides.Quickstart do
  @moduledoc false

  use FlintUIDocsWeb, :html

  def examples, do: ["counter-basic"]

  def init("counter-basic"), do: %{count: 0}

  def render("counter-basic", assigns) do
    ~H"""
    <div
      id="counter-demo"
      class="docs-live-example fl-cluster fl-items-center fl-justify-between fl-gap-md"
      data-live-example="counter-basic"
    >
      <p id="counter-value" role="status">Count: {@state.count}</p>
      <.button
        id="counter-increment"
        phx-click="increment"
        phx-value-example_id="counter-basic"
      >
        Increment
      </.button>
    </div>
    """
  end

  def handle_event("counter-basic", "increment", _params, state),
    do: {:ok, %{state | count: state.count + 1}}

  def handle_event(_example_id, _event, _params, _state), do: :error
end
