defmodule FlintUIDocsWeb.Docs.MenuMark do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :menu_mark

  alias Phoenix.LiveView.JS
  alias FlintUIDocsWeb.Components

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{tab: :styled, section: :usage, id: :basic, title: "Usage"},
      %{tab: :styled, section: :usage, id: :states, title: "States"},
      %{
        tab: :styled,
        section: :examples,
        id: :button,
        title: "Inside a Toggle",
        group_title: "Examples"
      },
      %{tab: :styled, section: :examples, id: :anchoring, title: "Composition"}
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content={
      ~s|The mark is decorative geometry for a control that opens and closes a panel. Put it inside the button and keep the accessible name, `aria-expanded`, and `aria-controls` on that button. The mark's three bars share one height, and the styled layer folds the outer bars into a close mark while the nearest ancestor reports `data-state="open"`.|
    } />
    <.preview {assigns} code={basic_code()}>
      <div
        id={"#{@preview_id}-mark"}
        data-state="closed"
        class="fl-cluster fl-items-center fl-gap-lg"
      >
        <Components.button
          variant="ghost"
          square
          aria-label="Toggle the menu mark"
          phx-click={
            JS.toggle_attribute({"data-state", "open", "closed"}, to: "##{@preview_id}-mark")
          }
        >
          <Components.menu_mark />
        </Components.button>
        <span class="fl-text-sm fl-text-toned">Click the button to open the mark.</span>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :states} = assigns) do
    ~H"""
    <.prose content="The closed mark shows three bars. The open mark fades the middle bar and rotates the outer two into an X. The state is never stored on the mark; it reads the nearest `data-state` ancestor, so the same markup works in a header, a drawer, a collapsible, or your own panel." />
    <.preview {assigns} code={states_code()}>
      <div class="fl-cluster fl-items-center fl-gap-xl">
        <div class="fl-stack fl-items-center fl-gap-sm">
          <span data-state="closed" class="fl-text-toned">
            <Components.menu_mark />
          </span>
          <span class="fl-text-xs fl-text-muted">closed</span>
        </div>
        <div class="fl-stack fl-items-center fl-gap-sm">
          <span data-state="open" class="fl-text-toned">
            <Components.menu_mark />
          </span>
          <span class="fl-text-xs fl-text-muted">open</span>
        </div>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :button} = assigns) do
    ~H"""
    <.prose content="The parent button owns the semantics. Keep `aria-expanded` in step with the panel and point `aria-controls` at it; the mark itself is always `aria-hidden`." />
    <.preview {assigns} code={button_code()} code_only />
    """
  end

  def render_section(%{section: :examples, id: :anchoring} = assigns) do
    ~H"""
    <.prose content={
      ~s|Any ancestor with `data-state="open"` drives the morph, so you can compose the mark into an existing state container without adding a hook. Set `--fl-menu-mark-size` on the mark or an ancestor to change its box.|
    } />
    <.preview {assigns} code={anchoring_code()} code_only />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="fl-cluster fl-items-center fl-gap-xl">
      <span id={"#{@parts_id}-closed"} data-state="closed" class="fl-text-toned">
        <Components.menu_mark />
      </span>
      <span id={"#{@parts_id}-open"} data-state="open" class="fl-text-toned">
        <Components.menu_mark />
      </span>
    </div>
    """
  end

  defp basic_code do
    """
    <div data-state="closed">
      <button type="button" aria-label="Menu" aria-expanded="false" aria-controls="site-nav">
        <.menu_mark />
      </button>
    </div>
    """
    |> String.trim()
  end

  defp states_code do
    """
    <span data-state="closed"><.menu_mark /></span>
    <span data-state="open"><.menu_mark /></span>
    """
    |> String.trim()
  end

  defp button_code do
    """
    <button type="button" aria-expanded="false" aria-controls="site-nav" aria-label="Menu">
      <.menu_mark />
    </button>
    """
    |> String.trim()
  end

  defp anchoring_code do
    """
    <div data-state="open">
      <.menu_mark />
    </div>
    """
    |> String.trim()
  end
end
