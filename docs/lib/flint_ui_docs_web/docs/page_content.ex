defmodule FlintUIDocsWeb.Docs.PageContent do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :page_content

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
        controls: [%{key: :gap, type: :select, default: "xl", label: "Gap"}]
      },
      %{
        tab: :styled,
        section: :examples,
        id: :page,
        title: "A page body",
        group_title: "Examples"
      },
      %{tab: :styled, section: :examples, id: :narrow, title: "A narrower measure"},
      %{tab: :css, section: :layout_inputs, id: :inputs, title: "Layout inputs"}
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content={
      ~s|A page content region is the block under a page header. It carries the page's block and inline padding, gaps its top-level regions with `gap`, and fills the main region in the shell's app layout. It adds no landmark of its own, so it normally sits inside the `main` that the shell renders.|
    } />

    <.prose content={
      ~s|The inline padding reads `--fl-page-padding-inline`, which the page header also reads. Set that variable once on an ancestor of both and the title and the content stay aligned. `gap` defaults to `xl`; use a stack inside one region when its own children need a different rhythm.|
    } />

    <.preview :let={props} {assigns} code={&basic_code/1} canvas_class="fl-p-0">
      <div
        class="fl-w-full fl-overflow-y-auto fl-rounded-md fl-border fl-border-default"
        style="block-size: 20rem; --fl-page-padding-inline: 1.5rem"
      >
        <Components.page_content gap={props.gap}>
          <div class="fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-lg">
            <p class="fl-text-highlighted fl-font-medium">Design tokens</p>
            <p class="fl-text-toned fl-text-sm">One source for color and spacing.</p>
          </div>
          <div class="fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-lg">
            <p class="fl-text-highlighted fl-font-medium">Components</p>
            <p class="fl-text-toned fl-text-sm">Accessible building blocks.</p>
          </div>
          <div class="fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-lg">
            <p class="fl-text-highlighted fl-font-medium">Utilities</p>
            <p class="fl-text-toned fl-text-sm">A small layout and token layer.</p>
          </div>
        </Components.page_content>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :page} = assigns) do
    ~H"""
    <.prose content={
      ~s|Put the page header next to the content, not inside it, and let both read the same `--fl-page-padding-inline`. A sticky header then covers the content it belongs to, and the title lines up with the first region at every width.|
    } />

    <.prose content={
      ~s|Set the page padding on the element that wraps both. Scoping it to the page body keeps a shell's rails at their own padding while the main region opts into a wider or narrower page measure.|
    } />

    <.preview {assigns} code={page_code()} canvas_class="fl-p-0">
      <div
        class="fl-w-full fl-overflow-y-auto fl-rounded-md fl-border fl-border-default"
        style="block-size: 24rem; --fl-page-padding-inline: 2rem"
      >
        <Components.page_header
          title="Reports"
          description="Monthly revenue, retention, and growth."
          sticky={false}
        >
          <:actions>
            <Components.button size="sm">Export</Components.button>
          </:actions>
        </Components.page_header>

        <Components.page_content gap="lg">
          <div class="fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-lg">
            <p class="fl-text-highlighted fl-font-medium">Revenue</p>
            <p class="fl-text-toned fl-text-sm">The first region starts where the title starts.</p>
          </div>
          <div class="fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-lg">
            <p class="fl-text-highlighted fl-font-medium">Retention</p>
            <p class="fl-text-toned fl-text-sm">One gap separates each top-level region.</p>
          </div>
        </Components.page_content>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :narrow} = assigns) do
    ~H"""
    <.prose content={
      ~s|The region does not cap its width; it is the page's body, not a measure. For a narrower column, set `--fl-page-content-padding-inline: 0` on the region itself and put a container inside, so the page does not double the inline padding. The region declares that variable, so an ancestor cannot override it; pass it through the region's `style` or a class.|
    } />

    <.preview {assigns} code={narrow_code()}>
      <Components.page_content
        class="fl-w-full"
        style="--fl-page-content-padding-inline: 0"
      >
        <Components.container
          size="sm"
          class="fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-lg"
        >
          <p class="fl-text-highlighted fl-font-medium">A capped column</p>
          <p class="fl-text-toned fl-text-sm">The container supplies the inline padding.</p>
        </Components.container>
      </Components.page_content>
    </.preview>
    """
  end

  def render_section(%{section: :layout_inputs, id: :inputs} = assigns) do
    ~H"""
    <.prose content={
      ~s|The styled layer sets `--fl-page-content-padding-inline`, `--fl-page-content-padding-block`, and `--fl-page-content-gap`. The inline padding falls back to `--fl-page-padding-inline`, then to `--fl-spacing-lg`. Override a variable on one region with `style` when the scale is not enough, and keep `gap` for the common case.|
    } />

    <.preview {assigns} code={layout_inputs_code()} code_only />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="fl-w-full" style="--fl-page-content-padding-block: var(--fl-spacing-sm)">
      <Components.page_content gap="sm">
        <div class="fl-rounded-lg fl-border fl-border-default fl-bg-subtle fl-p-md">
          First region
        </div>
        <div class="fl-rounded-lg fl-border fl-border-default fl-bg-subtle fl-p-md">
          Second region
        </div>
      </Components.page_content>
    </div>
    """
  end

  defp basic_code(props) do
    Snippet.tag(
      ".page_content",
      [Snippet.attr("gap", props.gap, "xl")],
      """
      <div class="fl-rounded-lg fl-border fl-p-lg">Design tokens</div>
      <div class="fl-rounded-lg fl-border fl-p-lg">Components</div>
      <div class="fl-rounded-lg fl-border fl-p-lg">Utilities</div>
      """
    )
  end

  defp page_code do
    """
    <div style="--fl-page-padding-inline: 2rem">
      <.page_header title="Reports" description="Monthly revenue, retention, and growth.">
        <:actions>
          <.button size="sm">Export</.button>
        </:actions>
      </.page_header>

      <.page_content gap="lg">
        <div class="fl-rounded-lg fl-border fl-p-lg">Revenue</div>
        <div class="fl-rounded-lg fl-border fl-p-lg">Retention</div>
      </.page_content>
    </div>
    """
    |> String.trim()
  end

  defp narrow_code do
    """
    <.page_content style="--fl-page-content-padding-inline: 0">
      <.container size="sm">
        <div class="fl-rounded-lg fl-border fl-p-lg">A capped column</div>
      </.container>
    </.page_content>
    """
    |> String.trim()
  end

  defp layout_inputs_code do
    """
    <.page_content style="--fl-page-content-gap: var(--fl-spacing-2xl)">
      <div>First region</div>
      <div>Second region</div>
    </.page_content>
    """
    |> String.trim()
  end
end
