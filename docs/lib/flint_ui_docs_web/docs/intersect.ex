defmodule FlintUIDocsWeb.Docs.Intersect do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :intersect

  alias FlintUIDocsWeb.Components

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{tab: :styled, section: :usage, id: :basic, title: "Usage"},
      %{tab: :styled, section: :usage, id: :root, title: "Root"},
      %{tab: :styled, section: :usage, id: :once, title: "Once"},
      %{tab: :styled, section: :usage, id: :events, title: "Intersect Event"},
      %{
        tab: :styled,
        section: :examples,
        id: :viewport,
        title: "Stream Pagination",
        group_title: "Examples"
      },
      %{tab: :styled, section: :examples, id: :fallback, title: "Without JavaScript"}
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content="The component renders the element it observes, so the root is the target. It adds no wrapper, which keeps list, table, and grid layouts untouched." />
    <.prose content={
      ~s|Scroll the stage. The box fades in when half of it is visible (`threshold="0.5"`). The hook writes `data-intersecting` on the root; the CSS below is the whole client-side contract.|
    } />

    <.preview {assigns} codes={[heex: basic_heex(), css: basic_css()]}>
      <div class="docs-intersection-stage">
        <div class="docs-intersection-spacer" aria-hidden="true"></div>
        <Components.intersect
          id="io-docs-basic"
          threshold="0.5"
          class="docs-intersection-box"
        >
          Scroll me into view
        </Components.intersect>
        <div class="docs-intersection-spacer" aria-hidden="true"></div>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :events} = assigns) do
    ~H"""
    <.prose content={
      ~s|Set `intersect_event` to push the element's visibility to the server. The hook pushes on every change, including the first time a visible element is observed, and never for the initial "not intersecting" state.|
    } />
    <.prose content="The payload carries the root `id`, `intersecting`, and `ratio`. Match `intersecting` when you only care about entering, and keep the handler idempotent: a reconnection can observe the element again." />

    <.preview {assigns} codes={[heex: events_heex(), elixir: events_handler()]} code_only />
    """
  end

  def render_section(%{section: :usage, id: :once} = assigns) do
    ~H"""
    <.prose content="`once` disconnects after the first intersection, so a reveal runs once and keeps its final state. The hook also sets `data-intersected` permanently, which lets the CSS read the first-visit state even without `once`." />

    <.preview {assigns} codes={[heex: once_heex(), css: once_css()]}>
      <div class="docs-intersection-stage">
        <div class="docs-intersection-spacer" aria-hidden="true"></div>
        <Components.intersect
          id="io-docs-once"
          threshold="0.5"
          once
          class="docs-intersection-box"
        >
          Reveal once, then stay
        </Components.intersect>
        <div class="docs-intersection-spacer" aria-hidden="true"></div>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :root} = assigns) do
    ~H"""
    <.prose content="By default the root is the browser viewport. Set `root` to the id of a scroll container when the element scrolls inside a panel. `root_margin` grows or shrinks that box, which is how you start loading before the element is actually visible." />

    <.preview {assigns} codes={[heex: root_heex()]}>
      <div id="io-docs-scroller" class="docs-intersection-stage">
        <div class="docs-intersection-spacer" style="block-size: 20rem" aria-hidden="true"></div>
        <Components.intersect
          id="io-docs-root"
          root="io-docs-scroller"
          root_margin="40px 0px"
          class="docs-intersection-box"
        >
          Scrolling inside the panel
        </Components.intersect>
        <div class="docs-intersection-spacer" aria-hidden="true"></div>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :viewport} = assigns) do
    ~H"""
    <.prose content="For a stream edge, use LiveView's own bindings. `phx-viewport-top` and `phx-viewport-bottom` are purpose-built for infinite pagination and include scroll anchoring and overrun correction that a general observer does not." />

    <.preview {assigns} code={viewport_heex()} code_only />
    """
  end

  def render_section(%{section: :examples, id: :fallback} = assigns) do
    ~H"""
    <.prose content="Observation is progressive enhancement. Without the bundle the element renders normally, nothing is observed, and content stays visible. Gate a reveal's hidden state on `data-enhanced` so a missing or failed bundle cannot remove content." />
    <.prose content="For scroll-linked effects that never need the server, CSS scroll-driven animations (`animation-timeline: view()`) can replace the observer entirely. Reach for this component when the server has to know the element was seen or should lazy-load a section." />

    <.preview {assigns} code={fallback_css()} code_lang={:css} code_only />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <Components.intersect
      id={"#{@parts_id}-observer"}
      class="docs-intersection-box"
      style="inline-size: 18rem"
    >
      Observed element
    </Components.intersect>
    """
  end

  defp basic_heex do
    """
    <.intersect id="pricing-card" threshold="0.5" class="reveal">
      ...
    </.intersect>
    """
    |> String.trim()
  end

  defp basic_css do
    """
    .reveal {
      transition: opacity 200ms, transform 200ms;
    }

    .reveal[data-enhanced]:not([data-intersecting]) {
      opacity: 0;
      transform: translateY(1rem);
    }
    """
    |> String.trim()
  end

  defp events_heex do
    """
    <.intersect
      id="pricing-card"
      intersect_event="card_seen"
      once
    >
      ...
    </.intersect>
    """
    |> String.trim()
  end

  defp events_handler do
    """
    def handle_event("card_seen", %{"id" => id, "intersecting" => true}, socket) do
      {:noreply, mark_seen(socket, id)}
    end

    def handle_event("card_seen", _params, socket), do: {:noreply, socket}
    """
    |> String.trim()
  end

  defp once_heex do
    """
    <.intersect id="pricing-card" once>
      ...
    </.intersect>
    """
    |> String.trim()
  end

  defp once_css do
    """
    #pricing-card[data-enhanced]:not([data-intersected]) {
      opacity: 0;
    }
    """
    |> String.trim()
  end

  defp root_heex do
    """
    <div id="activity" class="activity">
      <div id="activity-sentinel">
        <div style="block-size: 30rem"></div>

        <.intersect
          id="activity-marker"
          root="activity"
          root_margin="40px 0px"
        >
          Loading more…
        </.intersect>
      </div>
    </div>
    """
    |> String.trim()
  end

  defp viewport_heex do
    """
    <div id="lots" phx-update="stream" phx-viewport-bottom="load_more">
      <div :for={{id, lot} <- @streams.lots} id={id}>
        ...
      </div>
    </div>
    """
    |> String.trim()
  end

  defp fallback_css do
    """
    /* Only hide content once the hook has started observing. */
    [data-element="intersect"][data-enhanced]:not([data-intersecting]) {
      opacity: 0;
    }
    """
    |> String.trim()
  end
end
