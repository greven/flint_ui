defmodule FlintUIDocsWeb.Docs.PageSection do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :page_section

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
            key: :title_as,
            type: :select,
            default: "h2",
            label: "Heading",
            values: ~w(h2 h3 h4)
          }
        ]
      },
      %{
        tab: :styled,
        section: :examples,
        id: :horizontal,
        title: "Horizontal",
        group_title: "Examples"
      },
      %{tab: :styled, section: :examples, id: :actions, title: "Inline actions"},
      %{tab: :styled, section: :examples, id: :page, title: "Sections in a page"},
      %{tab: :css, section: :layout_inputs, id: :inputs, title: "Layout inputs"}
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content={
      ~s|A page section is one named region: a headline, a heading, an optional description, optional actions, and the content that belongs to them. It renders a `section` named by its title, so it appears in the landmark list and the heading outline together. `title_as` defaults to `h2`, which is right for a top-level region under the page's `h1`.|
    } />

    <.prose content={
      ~s|Use the `:leading` slot for an icon or avatar and `headline` for a short label above the title. Both sit outside the heading outline, so the title keeps naming the region. It also works inside a card body, a drawer, or a modal, because the contract is a named region rather than a page role.|
    } />

    <.preview :let={props} {assigns} code={&basic_code/1}>
      <div class="fl-w-full fl-max-w-lg">
        <Components.page_section
          title="Recent orders"
          headline="Workspace"
          description="The last seven days, newest first."
          title_as={props.title_as}
        >
          <:leading>
            <Components.avatar text="AL" size="sm" shape="square" />
          </:leading>

          <:actions>
            <Components.button size="sm" variant="surface">Export</Components.button>
          </:actions>

          <Components.stack gap="sm">
            <div class="fl-flex fl-items-center fl-justify-between fl-rounded-lg fl-border fl-border-default fl-p-md">
              <span class="fl-text-highlighted fl-text-sm fl-font-medium">#1042</span>
              <Components.badge variant="subtle" color="success" size="sm">Paid</Components.badge>
            </div>
            <div class="fl-flex fl-items-center fl-justify-between fl-rounded-lg fl-border fl-border-default fl-p-md">
              <span class="fl-text-highlighted fl-text-sm fl-font-medium">#1041</span>
              <Components.badge variant="subtle" color="warning" size="sm">Pending</Components.badge>
            </div>
          </Components.stack>
        </Components.page_section>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :horizontal} = assigns) do
    ~H"""
    <.prose content={
      ~s|`orientation="horizontal"` puts the text column beside the content instead of above it, which suits settings pages and split panels. The heading still comes first in the DOM, so the reading order does not change, and the layout stacks back to one column below the `md` breakpoint. The text column and the content column split the tracks in `--fl-page-section-columns`.|
    } />

    <.preview {assigns} code={horizontal_code()} canvas_class="fl-p-0">
      <div
        class="fl-w-full fl-overflow-y-auto fl-rounded-md fl-border fl-border-default"
        style="block-size: 22rem"
      >
        <Components.page_content>
          <Components.page_section
            orientation="horizontal"
            headline="Workspace settings"
            title="Notifications"
            description="Choose which events send an email. In-app notifications always stay on."
          >
            <:actions>
              <Components.button size="sm" variant="surface">Reset</Components.button>
            </:actions>

            <Components.stack gap="sm">
              <div class="fl-flex fl-items-center fl-justify-between fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-md">
                <div>
                  <p class="fl-text-highlighted fl-text-sm fl-font-medium">Weekly digest</p>
                  <p class="fl-text-toned fl-text-sm">A summary every Monday morning.</p>
                </div>
                <Components.badge variant="subtle" color="success" size="sm">On</Components.badge>
              </div>
              <div class="fl-flex fl-items-center fl-justify-between fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-md">
                <div>
                  <p class="fl-text-highlighted fl-text-sm fl-font-medium">Product updates</p>
                  <p class="fl-text-toned fl-text-sm">Release notes when a feature ships.</p>
                </div>
                <Components.badge variant="subtle" size="sm">Off</Components.badge>
              </div>
            </Components.stack>
          </Components.page_section>
        </Components.page_content>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :actions} = assigns) do
    ~H"""
    <.prose content={
      ~s|`:actions` sits at the inline end of the heading row by default, which suits a region action such as "Export" or "View all". Set `justify="start"` when the action belongs to the title itself, such as a link anchor: the heading keeps its own width, the row sorts from the inline start, and the action sits beside the title.|
    } />

    <.preview {assigns} code={actions_code()}>
      <div class="fl-w-full fl-max-w-lg">
        <Components.page_section
          title="Recent orders"
          justify="start"
          class="fl-p-lg fl-rounded-md fl-border fl-border-default"
        >
          <:actions>
            <Components.button size="sm" variant="ghost" icon="lucide-link">
              Copy link
            </Components.button>
          </:actions>

          <Components.stack gap="sm">
            <div class="fl-rounded-lg fl-border fl-border-default fl-p-md">#1042</div>
            <div class="fl-rounded-lg fl-border fl-border-default fl-p-md">#1041</div>
          </Components.stack>
        </Components.page_section>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :page} = assigns) do
    ~H"""
    <.prose content={
      ~s|Compose sections inside a page content region: the region owns the page padding and the gap between sections, and each section owns its heading row. Keep the heading levels in step with the page: the page header is the `h1`, so top-level sections are `h2` and a section nested in a section uses `h3`.|
    } />

    <.preview {assigns} code={page_code()} canvas_class="fl-p-0">
      <div
        class="fl-w-full fl-overflow-y-auto fl-rounded-md fl-border fl-border-default"
        style="block-size: 26rem; --fl-page-padding-inline: 1.5rem"
      >
        <Components.page_header
          title="Settings"
          description="Workspace preferences."
          sticky={false}
        />

        <Components.page_content gap="xl">
          <Components.page_section
            title="Members"
            description="People with access to this workspace."
          >
            <:actions>
              <Components.button size="sm" variant="surface">Invite</Components.button>
            </:actions>

            <div class="fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-md">
              <p class="fl-text-highlighted fl-text-sm fl-font-medium">Ada Lovelace</p>
              <p class="fl-text-toned fl-text-sm">Owner</p>
            </div>
          </Components.page_section>

          <Components.page_section
            title="Billing"
            description="Plan changes take effect at the end of the period."
          >
            <div class="fl-rounded-lg fl-border fl-border-default fl-bg-surface fl-p-md">
              <p class="fl-text-highlighted fl-text-sm fl-font-medium">Team plan</p>
              <p class="fl-text-toned fl-text-sm">Billed monthly.</p>
            </div>
          </Components.page_section>
        </Components.page_content>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :layout_inputs, id: :inputs} = assigns) do
    ~H"""
    <.prose content={
      ~s|The styled layer sets `--fl-page-section-gap`, the space between the header row and the content, `--fl-page-section-heading-gap` between the title and its description, and `--fl-page-section-title-size` for the title. The horizontal orientation adds `--fl-page-section-columns` for the two column tracks. The tag still comes from `title_as`, so the variables change the look and not the document outline.|
    } />

    <.preview {assigns} code={layout_inputs_code()} code_only />
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="fl-w-full" style="--fl-page-section-gap: var(--fl-spacing-sm)">
      <Components.page_section
        id={"#{@parts_id}-section"}
        title="Recent orders"
        headline="Workspace"
        description="The last seven days."
      >
        <:leading>
          <Components.avatar text="AL" size="sm" shape="square" />
        </:leading>

        <:actions>
          <Components.button size="sm" variant="surface">Export</Components.button>
        </:actions>

        <div class="fl-rounded-lg fl-border fl-border-default fl-bg-subtle fl-p-md">
          Order rows
        </div>
      </Components.page_section>
    </div>
    """
  end

  defp basic_code(props) do
    Snippet.tag(
      ".page_section",
      [
        ~s(title="Recent orders"),
        ~s(headline="Workspace"),
        ~s(description="The last seven days, newest first."),
        Snippet.attr("title_as", props.title_as, "h2")
      ],
      """
      <:leading>
        <.avatar text="AL" size="sm" shape="square" />
      </:leading>

      <:actions>
        <.button size="sm" variant="surface">Export</.button>
      </:actions>

      <.stack gap="sm">
        <div class="fl-rounded-lg fl-border fl-p-md">#1042</div>
        <div class="fl-rounded-lg fl-border fl-p-md">#1041</div>
      </.stack>
      """
    )
  end

  defp horizontal_code do
    """
    <.page_section
      orientation="horizontal"
      headline="Workspace settings"
      title="Notifications"
      description="Choose which events send an email."
    >
      <:actions>
        <.button size="sm" variant="surface">Reset</.button>
      </:actions>

      <.stack gap="sm">
        <div class="fl-rounded-lg fl-border fl-p-md">Weekly digest</div>
        <div class="fl-rounded-lg fl-border fl-p-md">Product updates</div>
      </.stack>
    </.page_section>
    """
    |> String.trim()
  end

  defp actions_code do
    """
    <.page_section title="Recent orders" justify="start">
      <:actions>
        <.button size="sm" variant="ghost" icon="lucide-link">Copy link</.button>
      </:actions>

      <.stack gap="sm">
        <div class="fl-rounded-lg fl-border fl-p-md">#1042</div>
        <div class="fl-rounded-lg fl-border fl-p-md">#1041</div>
      </.stack>
    </.page_section>
    """
    |> String.trim()
  end

  defp page_code do
    """
    <.page_header title="Settings" description="Workspace preferences." />

    <.page_content gap="xl">
      <.page_section title="Members" description="People with access to this workspace.">
        <:actions>
          <.button size="sm" variant="surface">Invite</.button>
        </:actions>
        <div class="fl-rounded-lg fl-border fl-p-md">Ada Lovelace</div>
      </.page_section>

      <.page_section title="Billing" description="Plan changes take effect at the end of the period.">
        <div class="fl-rounded-lg fl-border fl-p-md">Team plan</div>
      </.page_section>
    </.page_content>
    """
    |> String.trim()
  end

  defp layout_inputs_code do
    """
    <.page_section
      orientation="horizontal"
      title="Members"
      style="--fl-page-section-columns: 16rem minmax(0, 1fr)"
    >
      <div>Ada Lovelace</div>
    </.page_section>
    """
    |> String.trim()
  end
end
