defmodule FlintUIDocsWeb.Docs.ScrollArea do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :scroll_area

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
          %{key: :visibility, type: :select, default: "hover", label: "Visibility"},
          %{key: :orientation, type: :select, default: "vertical", label: "Orientation"},
          %{key: :size, type: :select, default: "md", label: "Size"},
          %{key: :color, type: :select, default: "neutral", label: "Color"},
          %{key: :fade, type: :boolean, default: false, label: "Fade"}
        ]
      },
      %{
        tab: :styled,
        section: :usage,
        id: :visibility,
        title: "Visibility"
      },
      %{
        tab: :styled,
        section: :usage,
        id: :fade,
        title: "Edge Fade",
        controls: [%{key: :fade, type: :boolean, default: true, label: "Fade"}]
      },
      %{
        tab: :styled,
        section: :examples,
        id: :following,
        title: "Following New Content",
        group_title: "Examples"
      },
      %{
        tab: :styled,
        section: :examples,
        id: :horizontal,
        title: "Horizontal Content"
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content="The root needs a bounded size. Set one with an inline `style` (`block-size: 16rem`) when the component owns the frame, or let a flex parent size it (`fl-flex-1` with `fl-min-h-0`). The viewport scrolls; the root clips the bars and the rounded corners." />
    <.preview :let={props} {assigns} code={&basic_code/1}>
      <Components.scroll_area
        id="scroll-basic"
        visibility={props.visibility}
        orientation={props.orientation}
        size={props.size}
        color={props.color}
        fade={props.fade}
        class="fl-w-full fl-max-w-md fl-rounded-lg fl-border fl-border-default"
        style="block-size: 16rem"
      >
        <div class="fl-stack fl-gap-sm fl-p-md">
          <p :for={n <- 1..12} class="fl-text-sm fl-text-toned">
            Item {n} — a line of content that stays inside the stable frame.
          </p>
        </div>
      </Components.scroll_area>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :visibility} = assigns) do
    ~H"""
    <.prose content="`hover` shows the overlay while the pointer is over the area or while scrolling. `scroll` only shows it during scrolling. `always` keeps it visible whenever the axis overflows. `native` never replaces the browser scrollbar." />
    <.preview {assigns} code={visibility_code()}>
      <div class="fl-flex fl-flex-wrap fl-gap-lg fl-w-full">
        <div
          :for={mode <- ~w(hover scroll always native)}
          class="fl-stack fl-gap-sm"
          style="flex: 1 1 9.5rem"
        >
          <span class="fl-text-xs fl-font-medium fl-text-muted">{mode}</span>
          <Components.scroll_area
            id={"scroll-#{mode}"}
            visibility={mode}
            class="fl-rounded-lg fl-border fl-border-default"
            style="block-size: 8rem"
          >
            <div class="fl-stack fl-gap-xs fl-p-sm">
              <p :for={n <- 1..8} class="fl-text-sm fl-text-toned">Line {n}</p>
            </div>
          </Components.scroll_area>
        </div>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :fade} = assigns) do
    ~H"""
    <.prose content="`fade` masks the viewport edges when content is hidden behind them. The hook publishes `data-overflow-y-start` and `data-overflow-y-end` (plus the x equivalents), so the fade updates as the user scrolls." />
    <.preview :let={props} {assigns} code={&fade_code/1}>
      <Components.scroll_area
        id="scroll-fade"
        fade={props.fade}
        class="fl-w-full fl-max-w-md fl-rounded-lg fl-border fl-border-default"
        style="block-size: 13rem"
      >
        <div class="fl-stack fl-gap-sm fl-p-md">
          <p :for={n <- 1..14} class="fl-text-sm fl-text-toned">Line {n}</p>
        </div>
      </Components.scroll_area>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :following} = assigns) do
    ~H"""
    <.prose content="`stick_to_end` follows new content only while the user is already at the end. Scrolling up releases the pin; scrolling back re-engages it. The root exposes `data-stuck` while the pin is active. Use `FlintUI.scroll_to/3` for an explicit jump." />
    <.preview {assigns} code={following_code()}>
      <div class="fl-stack fl-gap-sm fl-w-full fl-max-w-md">
        <Components.scroll_area
          id="scroll-follow"
          stick_to_end
          class="fl-rounded-lg fl-border fl-border-default"
          style="block-size: 13rem"
        >
          <div class="fl-stack fl-gap-sm fl-p-md">
            <p :for={n <- 1..12} class="fl-text-sm fl-text-toned">Message {n}</p>
          </div>
        </Components.scroll_area>
        <Components.button
          size="sm"
          variant="outline"
          phx-click={FlintUI.scroll_to("scroll-follow", :bottom)}
        >
          Jump to latest
        </Components.button>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :horizontal} = assigns) do
    ~H"""
    <.prose content="Use the horizontal `orientation` for wide tables, code blocks, and non-snap card rows. For a snapping carousel, use the `fl-reel` utility inside a vertical scroll area instead." />
    <.preview {assigns} code={horizontal_code()}>
      <Components.scroll_area
        id="scroll-horizontal"
        orientation="horizontal"
        class="fl-w-full fl-rounded-lg fl-border fl-border-default"
      >
        <div class="fl-p-md" style="inline-size: 42rem">
          <p class="fl-text-sm fl-text-toned">
            A wide row that scrolls horizontally without changing the page layout.
          </p>
        </div>
      </Components.scroll_area>
    </.preview>
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <Components.scroll_area
      id={"#{@parts_id}-scroll"}
      orientation="both"
      visibility="always"
      class="fl-w-full fl-max-w-sm fl-rounded-lg fl-border fl-border-default"
      style="block-size: 10rem"
    >
      <div class="fl-stack fl-gap-sm fl-p-md" style="inline-size: 26rem">
        <p :for={n <- 1..10} class="fl-text-sm fl-text-toned">Part line {n}</p>
      </div>
    </Components.scroll_area>
    """
  end

  defp basic_code(props) do
    Snippet.tag(
      ".scroll_area",
      [
        ~s(id="scroll-basic"),
        Snippet.attr("visibility", props.visibility, "hover"),
        Snippet.attr("orientation", props.orientation, "vertical"),
        Snippet.attr("size", props.size, "md"),
        Snippet.attr("color", props.color, "neutral"),
        Snippet.flag("fade", props.fade),
        ~s(class="fl-w-full fl-max-w-md fl-rounded-lg fl-border fl-border-default"),
        ~s(style="block-size: 16rem")
      ],
      """
      <div class="fl-stack fl-gap-sm fl-p-md">
        <p :for={n <- 1..12}>Item {n}</p>
      </div>
      """
      |> String.trim()
    )
  end

  defp visibility_code do
    """
    <div class="fl-flex fl-flex-wrap fl-gap-lg fl-w-full">
      <div
        :for={mode <- ~w(hover scroll always native)}
        class="fl-stack fl-gap-sm"
        style="flex: 1 1 9.5rem"
      >
        <span class="fl-text-xs fl-font-medium fl-text-muted">{mode}</span>
        <.scroll_area
          id={"activity-" <> mode}
          visibility={mode}
          class="fl-rounded-lg fl-border fl-border-default"
          style="block-size: 8rem"
        >
          <div class="fl-stack fl-gap-xs fl-p-sm">
            <p :for={n <- 1..8}>Line {n}</p>
          </div>
        </.scroll_area>
      </div>
    </div>
    """
    |> String.trim()
  end

  defp fade_code(props) do
    Snippet.tag(
      ".scroll_area",
      [
        ~s(id="changelog"),
        Snippet.flag("fade", props.fade),
        ~s(class="fl-w-full fl-max-w-md fl-rounded-lg fl-border fl-border-default"),
        ~s(style="block-size: 13rem")
      ],
      """
      <div class="fl-stack fl-gap-sm fl-p-md">
        <p :for={n <- 1..14}>Line {n}</p>
      </div>
      """
      |> String.trim()
    )
  end

  defp following_code do
    """
    <div class="fl-stack fl-gap-sm fl-w-full fl-max-w-md">
      <.scroll_area
        id="chat"
        stick_to_end
        class="fl-rounded-lg fl-border fl-border-default"
        style="block-size: 13rem"
      >
        <div class="fl-stack fl-gap-sm fl-p-md">
          <p :for={n <- 1..12}>Message {n}</p>
        </div>
      </.scroll_area>

      <.button phx-click={FlintUI.scroll_to("chat", :bottom)}>
        Jump to latest
      </.button>
    </div>
    """
    |> String.trim()
  end

  defp horizontal_code do
    """
    <.scroll_area
      id="wide"
      orientation="horizontal"
      class="fl-w-full fl-rounded-lg fl-border fl-border-default"
    >
      <div class="fl-p-md" style="inline-size: 42rem">
        ...
      </div>
    </.scroll_area>
    """
    |> String.trim()
  end
end
