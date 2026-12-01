defmodule FlintUIDocsWeb.Docs.PageHeader do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :page_header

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
          %{key: :sticky, type: :boolean, default: true, label: "Sticky"},
          %{key: :surface, type: :select, default: "solid", label: "Surface"},
          %{key: :outline, type: :boolean, default: true, label: "Outline"},
          %{
            key: :align,
            type: :select,
            default: "center",
            label: "Align",
            values: ~w(center start)
          }
        ]
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content={
      ~s|A page header belongs to the page inside `main`, not to the site. Use it for the page title, description, breadcrumbs, actions, metadata, and a tab row; use the `.header` component for the global brand and account bar.|
    } />

    <.prose content={
      ~s|`align` sets where the actions sit in the title row. `center` centres them against the heading column; when a description or metadata makes that column taller than the title, `start` keeps the actions on the title line. Toggle it below.|
    } />

    <.preview :let={props} {assigns} code={&usage_code/1} canvas_class="fl-p-0" flush>
      <div
        class="fl-overflow-y-auto fl-rounded-md fl-border fl-border-default"
        style="block-size: 24rem"
      >
        <Components.page_header
          title="Dashboard"
          description="Everything happening in your workspace today."
          sticky={props.sticky}
          surface={props.surface}
          outline={props.outline}
          align={props.align}
        >
          <:breadcrumbs>
            <Components.breadcrumbs>
              <Components.breadcrumbs_item navigate="/">Home</Components.breadcrumbs_item>
              <Components.breadcrumbs_item current>Dashboard</Components.breadcrumbs_item>
            </Components.breadcrumbs>
          </:breadcrumbs>

          <:meta>
            <Components.badge variant="subtle" size="sm">Live</Components.badge>
            <Components.badge variant="subtle" color="success" size="sm">Healthy</Components.badge>
          </:meta>

          <:actions>
            <Components.button variant="ghost" size="sm">Share</Components.button>
            <Components.button size="sm" icon="lucide-plus">New project</Components.button>
          </:actions>

          <:tabs>
            <Components.tabs id={"#{@preview_id}-page-tabs"} value="overview" label="Page sections">
              <:tab value="overview">Overview</:tab>
              <:tab value="activity">Activity</:tab>
              <:tab value="settings">Settings</:tab>
            </Components.tabs>
          </:tabs>
        </Components.page_header>

        <div class="fl-p-lg fl-stack fl-gap-sm fl-text-toned">
          <p>Scroll this panel. A sticky page header stays at the top of its scroll container.</p>
          <p :for={n <- 1..8}>Section {n}. The page header scrolls away when `sticky` is false.</p>
        </div>
      </div>
    </.preview>
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <Components.page_header
      title="Dashboard"
      description="A local page header."
      sticky={false}
      class="fl-rounded-md fl-border fl-border-default"
    >
      <:breadcrumbs>
        <Components.breadcrumbs>
          <Components.breadcrumbs_item navigate="/">Home</Components.breadcrumbs_item>
          <Components.breadcrumbs_item current>Dashboard</Components.breadcrumbs_item>
        </Components.breadcrumbs>
      </:breadcrumbs>

      <:actions>
        <Components.button size="sm">New project</Components.button>
      </:actions>
    </Components.page_header>
    """
  end

  defp usage_code(props) do
    Snippet.tag(
      ".page_header",
      [
        ~s(title="Dashboard"),
        ~s(description="Everything happening in your workspace today."),
        Snippet.attr("sticky", props.sticky, true),
        Snippet.attr("surface", props.surface, "solid"),
        Snippet.attr("outline", props.outline, true),
        Snippet.attr("align", props.align, "center")
      ],
      """
      <:breadcrumbs>
        <.breadcrumbs>
          <.breadcrumbs_item navigate="/">Home</.breadcrumbs_item>
          <.breadcrumbs_item current>Dashboard</.breadcrumbs_item>
        </.breadcrumbs>
      </:breadcrumbs>

      <:meta>
        <.badge variant="subtle" size="sm">Live</.badge>
      </:meta>

      <:actions>
        <.button size="sm">New project</.button>
      </:actions>

      <:tabs>
        <.tabs id="page-tabs" value="overview" label="Page sections">
          <:tab value="overview">Overview</:tab>
          <:tab value="activity">Activity</:tab>
        </.tabs>
      </:tabs>
      """
    )
  end
end
