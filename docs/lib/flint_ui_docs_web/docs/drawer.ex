defmodule FlintUIDocsWeb.Docs.Drawer do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :drawer, wide: true

  alias FlintUIDocsWeb.Components
  alias FlintUIDocsWeb.Docs.Snippet

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{
        tab: :styled,
        section: :usage,
        id: :basic,
        title: "Usage",
        controls: [
          %{
            key: :side,
            type: :select,
            default: "end",
            label: "Side",
            values: ~w(start end top bottom)
          },
          %{
            key: :size,
            type: :select,
            default: "md",
            label: "Size",
            values: ~w(xs sm md lg xl full)
          },
          %{
            key: :collapse,
            type: :select,
            default: "always",
            label: "Collapse",
            values: ~w(always md never)
          },
          %{
            key: :backdrop,
            type: :select,
            default: "dim",
            label: "Backdrop",
            values: ~w(dim blur none)
          },
          %{
            key: :modal,
            type: :boolean,
            default: true,
            label: "Modal"
          }
        ]
      },
      %{tab: :styled, section: :usage, id: :sizes, title: "Sizes"},
      %{
        tab: :styled,
        section: :usage,
        id: :inset,
        title: "Inset and offset",
        controls: [
          %{key: :inset, type: :boolean, default: true, label: "Inset"},
          %{key: :offset, type: :number, default: 0, label: "Offset (px)"}
        ]
      },
      %{
        tab: :styled,
        section: :usage,
        id: :sides,
        title: "Sides and drag",
        controls: [%{key: :show_handle, type: :boolean, default: true, label: "Handle"}]
      },
      %{tab: :styled, section: :usage, id: :snap, title: "Bottom sheet"},
      %{tab: :styled, section: :usage, id: :stacking, title: "Stacking with modals"},
      %{tab: :styled, section: :usage, id: :controlled, title: "Controlled state"}
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content="A drawer is a panel anchored to a viewport edge. Point any control at it with `data-drawer-toggle` and the hook wires `aria-controls` and `aria-expanded` and moves focus into the panel. While it is modal (the default) the rest of the page is inert and scrolling is locked; set `modal` to `false` for a non-blocking panel that leaves the page interactive." />
    <.prose content="`side` picks the edge, `size` sets the sliding-axis size, and `backdrop` chooses the scrim. The built-in close button, the backdrop, Escape, following a link, and live navigation all close it." />

    <.preview :let={props} {assigns} code={&basic_code/1}>
      <Components.button
        variant="surface"
        data-drawer-toggle={"#{@preview_id}-drawer-basic"}
      >
        Open drawer
      </Components.button>

      <Components.drawer
        id={"#{@preview_id}-drawer-basic"}
        side={props.side}
        size={props.size}
        collapse={props.collapse}
        backdrop={props.backdrop}
        modal={props.modal}
      >
        <:title>Filters</:title>
        <:description>Narrow the project list.</:description>
        <div class="fl-stack fl-gap-sm">
          <Components.input name="query" label="Search" placeholder="Project name" />
          <Components.checkbox name="archived" label="Include archived" />
        </div>
        <:footer>
          <Components.button variant="surface" size="sm">Reset</Components.button>
          <Components.button variant="solid" size="sm">Apply</Components.button>
        </:footer>
      </Components.drawer>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :sizes} = assigns) do
    ~H"""
    <.prose content="`size` sets the width of a side drawer and the height of a top or bottom drawer. `full` takes the whole axis." />

    <.preview {assigns} code={sizes_code()}>
      <div class="flex flex-wrap items-center justify-center gap-2">
        <Components.button
          :for={size <- ~w(xs sm md lg xl full)}
          data-drawer-toggle={"#{@preview_id}-drawer-size-#{size}"}
        >
          {size}
        </Components.button>
      </div>

      <Components.drawer
        :for={size <- ~w(xs sm md lg xl full)}
        id={"#{@preview_id}-drawer-size-#{size}"}
        size={size}
      >
        <:title>{String.capitalize(size)} drawer</:title>
        <p>The panel takes its sliding-axis size from the preset.</p>
      </Components.drawer>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :inset} = assigns) do
    ~H"""
    <.prose content="`inset` keeps a token-based gutter from the viewport edge and rounds the panel. It reads `--fl-drawer-inset` for the gap." />
    <.prose content="`offset` sets the same gutter in pixels. It defaults to `0`, so it adds no extra gap. A positive `offset` wins for the spacing while `inset` still rounds the corners." />

    <.preview :let={props} {assigns} code={&inset_code/1}>
      <Components.button data-drawer-toggle={"#{@preview_id}-drawer-inset"}>
        Open inset drawer
      </Components.button>

      <Components.drawer
        id={"#{@preview_id}-drawer-inset"}
        inset={props.inset}
        offset={props.offset}
        size="sm"
      >
        <:title>Inset panel</:title>
        <p>The panel floats inside the viewport edge.</p>
      </Components.drawer>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :sides} = assigns) do
    ~H"""
    <.prose content="Side drawers dismiss when you swipe the panel toward its edge. Vertical scrolling inside the body keeps working, so only a mostly horizontal gesture starts the drag. Top and bottom drawers show a grab handle; drag the handle to dismiss them." />
    <.prose content="Set `show_handle={false}` to hide the bar; the header then becomes the drag origin. As you drag, the backdrop fades with the gesture and reaches zero at the close threshold, so letting go at that point feels like the panel has already left." />

    <.preview :let={props} {assigns} code={&sides_code/1}>
      <div class="flex flex-wrap items-center justify-center gap-2">
        <Components.button
          :for={side <- ~w(start end top bottom)}
          data-drawer-toggle={"#{@preview_id}-drawer-side-#{side}"}
        >
          {side}
        </Components.button>
      </div>

      <Components.drawer
        :for={side <- ~w(start end top bottom)}
        id={"#{@preview_id}-drawer-side-#{side}"}
        side={side}
        size="sm"
        drag="dismiss"
        show_handle={props.show_handle}
      >
        <:title>{String.capitalize(side)} drawer</:title>
        <p>Drag the panel toward its edge to dismiss it.</p>
      </Components.drawer>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :snap} = assigns) do
    ~H"""
    <.prose content="A bottom sheet can rest at several heights. `snap_points` lists fractions of the viewport, from least visible to most visible; the drawer opens at the largest point and snaps to the nearest one on release. Dragging below the smallest point past `close_threshold` dismisses it, and the backdrop fades out with the sheet so it is gone at that point." />

    <.preview {assigns} code={snap_code()}>
      <Components.button data-drawer-toggle={"#{@preview_id}-drawer-snap"}>
        Open bottom sheet
      </Components.button>

      <Components.drawer
        id={"#{@preview_id}-drawer-snap"}
        side="bottom"
        drag="snap"
        snap_points={[0.2, 0.4, 0.6, 0.8, 1.0]}
        close_threshold={0.2}
      >
        <:title>Share project</:title>
        <:description>Grab the handle to resize the sheet.</:description>
        <div class="fl-stack fl-gap-sm">
          <Components.input name="email" type="email" label="Invite by email" />
          <Components.button variant="solid">Send invite</Components.button>
        </div>
      </Components.drawer>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :stacking} = assigns) do
    ~H"""
    <.prose content="Drawers and modals are both native dialogs. Opening either one puts it in the browser's top layer, so a modal opened from inside a drawer appears above it without z-index management. The topmost dialog owns focus, `Escape`, and outside-click handling, and closing it returns focus to the control that opened it." />
    <.prose content="A non-modal drawer uses the normal stacking context and intentionally stays out of the top layer. Keep `modal` at its default when a sheet needs to participate in the stack." />
    <.preview {assigns} code={stacking_code()} code_only />
    """
  end

  def render_section(%{section: :usage, id: :controlled} = assigns) do
    ~H"""
    <.prose content="`opened` is the server-driven state. Set `close_event` (and optionally `open_event` or `toggle_event`) to push user changes back to the server. Server-driven changes do not echo those events." />
    <.preview {assigns} code={controlled_code()} code_only />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="flex fl-w-full justify-center py-6">
      <dialog
        id={"#{@parts_id}-drawer"}
        open
        data-element="drawer"
        data-part="root"
        data-drawer
        data-state="open"
        data-side="end"
        data-collapse="always"
        data-size="md"
        data-backdrop="dim"
        data-drag="snap"
        aria-labelledby={"#{@parts_id}-title"}
        class="fl-w-full fl-max-w-sm"
        style="position: relative; inset: auto; visibility: visible; pointer-events: auto;"
      >
        <div data-part="backdrop" aria-hidden="true" style="display: none"></div>
        <div
          data-part="panel"
          tabindex="-1"
          style="position: relative; inset: auto; inline-size: 100%; block-size: auto; max-block-size: none; transform: none; box-shadow: none;"
        >
          <div data-part="handle" aria-hidden="true"></div>
          <div data-part="header">
            <h2 data-part="title" id={"#{@parts_id}-title"}>Filters</h2>
            <p data-part="description" id={"#{@parts_id}-description"}>
              Narrow the project list.
            </p>
          </div>
          <button type="button" data-element="close_button" data-part="close" aria-label="Close">
            <span data-part="close-icon" aria-hidden="true">&times;</span>
          </button>
          <div data-part="body">
            <p>The body scrolls independently of the header and footer.</p>
          </div>
          <div data-part="footer">
            <Components.button size="sm" variant="surface">Reset</Components.button>
            <Components.button size="sm" variant="solid">Apply</Components.button>
          </div>
        </div>
      </dialog>
    </div>
    """
  end

  defp basic_code(props) do
    Snippet.tag(
      ".drawer",
      [
        ~s(id="filters"),
        Snippet.attr("side", props.side, "end"),
        Snippet.attr("size", props.size, "md"),
        Snippet.attr("collapse", props.collapse, "always"),
        Snippet.attr("backdrop", props.backdrop, "dim"),
        Snippet.attr("modal", props.modal, true)
      ],
      """
      <:title>Filters</:title>
      <:description>Narrow the project list.</:description>
      <.input name="query" label="Search" placeholder="Project name" />
      <.checkbox name="archived" label="Include archived" />
      <:footer>
        <.button variant="surface" size="sm">Reset</.button>
        <.button variant="solid" size="sm">Apply</.button>
      </:footer>
      """
    )
  end

  defp sizes_code do
    """
    <.button data-drawer-toggle="filters">Open drawer</.button>

    <.drawer id="filters" size="lg">
      <:title>Large drawer</:title>
      <p>The panel takes its width from the preset.</p>
    </.drawer>
    """
    |> String.trim()
  end

  defp inset_code(props) do
    """
    <.button data-drawer-toggle="filters">Open drawer</.button>

    #{Snippet.tag(".drawer",
    [~s(id="filters"), Snippet.attr("inset", props.inset, true), Snippet.attr("offset", props.offset, 0), ~s(size="sm")],
    """
    <:title>Inset panel</:title>
    <p>The panel floats inside the viewport edge.</p>
    """)}
    """
    |> String.trim()
  end

  defp sides_code(props) do
    """
    <.button data-drawer-toggle="filters">Open drawer</.button>

    <.drawer id="filters" side="start" drag="dismiss" #{Snippet.attr("show_handle", props.show_handle, true)}>
      <:title>Start drawer</:title>
      <p>Drag the panel toward its edge to dismiss it.</p>
    </.drawer>
    """
    |> String.trim()
  end

  defp snap_code do
    """
    <.button data-drawer-toggle="share">Open bottom sheet</.button>

    <.drawer
      id="share"
      side="bottom"
      drag="snap"
      snap_points={[0.2, 0.4, 0.6, 0.8, 1.0]}
      close_threshold={0.2}
    >
      <:title>Share project</:title>
      <:description>Grab the handle to resize the sheet.</:description>
      <.input name="email" type="email" label="Invite by email" />
      <.button variant="solid">Send invite</.button>
    </.drawer>
    """
    |> String.trim()
  end

  defp stacking_code do
    """
    <.button data-drawer-toggle="filters">Open drawer</.button>

    <.drawer id="filters">
      <:title>Filters</:title>
      <.button phx-click={FlintUI.open_modal("invite")}>Invite</.button>
    </.drawer>

    <.modal id="invite">
      <:title>Invite a teammate</:title>
      <p>The modal sits above the open drawer.</p>
    </.modal>
    """
    |> String.trim()
  end

  defp controlled_code do
    """
    <.drawer
      id="filters"
      opened={@filters_open}
      close_event="filters_closed"
      toggle_event="filters_toggled"
    >
      <:title>Filters</:title>
      ...
    </.drawer>
    """
    |> String.trim()
  end
end
