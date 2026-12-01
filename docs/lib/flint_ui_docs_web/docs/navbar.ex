defmodule FlintUIDocsWeb.Docs.Navbar do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :navbar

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
          %{key: :variant, type: :select, default: "segmented", label: "Variant"},
          %{key: :color, type: :select, default: "neutral", label: "Color"},
          %{key: :size, type: :select, default: "md", label: "Size"},
          %{key: :gap, type: :select, default: "xs", label: "Gap"},
          %{key: :disabled, type: :boolean, default: false, label: "Disabled"},
          %{key: :grow, type: :boolean, default: false, label: "Grow"},
          %{key: :justify, type: :select, default: "start", label: "Justify"},
          %{
            key: :position,
            type: :select,
            default: "center",
            values: ~w(start center end),
            label: "Menu position"
          },
          %{key: :open_on_hover, type: :boolean, default: false, label: "Open menu on hover"}
        ]
      },
      %{
        tab: :styled,
        section: :examples,
        id: :outlined,
        title: "Outlined and Disabled",
        group_title: "Examples"
      },
      %{
        tab: :styled,
        section: :examples,
        id: :edge,
        title: "Attached to an Edge"
      },
      %{
        tab: :styled,
        section: :examples,
        id: :bleed,
        title: "Aligned to the Content Edge"
      }
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content="A navbar is a horizontal navigation landmark. Use `navbar_item` for direct links and `navbar_menu` for an item that reveals a menu of links. Mark the current page with `active`." />
    <.prose content="`variant` chooses the treatment: `segmented` paints an inset fill behind the active item, `outlined` keeps that fill and adds a rail below the list, and `minimal` renders plain links with no fill or rail." />
    <.preview :let={props} {assigns} code={&main_code/1}>
      <div class="fl-w-full">
        <Components.navbar
          variant={props.variant}
          color={props.color}
          size={props.size}
          gap={props.gap}
          grow={props.grow}
          justify={props.justify}
          disabled={props.disabled}
        >
          <Components.navbar_item navigate="/">Home</Components.navbar_item>
          <Components.navbar_item navigate="/components" active>
            Components
          </Components.navbar_item>
          <Components.navbar_menu
            label="Resources"
            icon="lucide-book-open"
            open_on_hover={props.open_on_hover}
            position={props.position}
          >
            <Components.navbar_menu_item navigate="/getting-started/introduction">
              Getting started
            </Components.navbar_menu_item>
            <Components.navbar_menu_item navigate="/guides/theming">
              Theming
            </Components.navbar_menu_item>
            <Components.navbar_menu_item navigate="/guides/icons">Icons</Components.navbar_menu_item>
          </Components.navbar_menu>
        </Components.navbar>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :outlined} = assigns) do
    ~H"""
    <.prose content={
      ~S|Set `variant="outlined"` for the segmented treatment with a tabs-style rail: the active fill sits inset from a shared rule below the list, and the active item or open menu trigger carries an inset indicator on the rule. `color` builds the indicator and tints the active fill. The rail adds a little vertical padding, so the fill never touches it. The outlined variant stays on one row; pair it with `scrollable` or `fadable` when the items can overflow.|
    } />
    <.prose content="When another element already draws the edge, set `outline={false}` so the rail does not stack a second border; see Attached to an Edge." />
    <.prose content="Set `disabled` on an item to render it as non-focusable text, even when it has a destination. Set `disabled` on the navbar to make the whole landmark inert." />
    <.preview {assigns} code={outlined_code()}>
      <div class="fl-w-full">
        <Components.navbar variant="outlined" color="primary">
          <Components.navbar_item navigate="/">Home</Components.navbar_item>
          <Components.navbar_item navigate="/components" active>Components</Components.navbar_item>
          <Components.navbar_item navigate="/changelog" disabled>Changelog</Components.navbar_item>
          <Components.navbar_menu label="Resources" icon="lucide-book-open">
            <Components.navbar_menu_item navigate="/guides/theming">
              Theming
            </Components.navbar_menu_item>
            <Components.navbar_menu_item navigate="/guides/icons">Icons</Components.navbar_menu_item>
            <Components.navbar_menu_item disabled>API reference</Components.navbar_menu_item>
          </Components.navbar_menu>
        </Components.navbar>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :edge} = assigns) do
    ~H"""
    <.prose content={
      ~s|An outlined navbar can own the bottom edge of its container, or borrow one that is already there. Set `outline={false}` when the container draws the edge—such as a header's bottom border. The rule becomes transparent, the active indicator paints over the shared border, and the two rules never stack. The header below keeps its full-width bottom border and caps its content with `container`.|
    } />

    <.preview {assigns} code={edge_code()} canvas_class="fl-p-0">
      <div class="fl-w-full fl-bg-subtle fl-p-md">
        <Components.header
          id={"#{@preview_id}-edge-header"}
          container
          surface="solid"
          sticky={false}
          size="sm"
          collapse="never"
          class="fl-rounded-md fl-overflow-hidden"
          style="--fl-header-container-size: 32rem; --fl-header-padding-inline: var(--fl-spacing-md)"
        >
          <:brand>
            <Components.icon name="lucide-box" class="fl-text-toned" /> FlintUI
          </:brand>

          <:secondary>
            <Components.navbar
              variant="outlined"
              outline={false}
              label="Documentation sections"
            >
              <Components.navbar_item navigate="/" active>Overview</Components.navbar_item>
              <Components.navbar_item navigate="/api">API</Components.navbar_item>
              <Components.navbar_item navigate="/themes">Themes</Components.navbar_item>
            </Components.navbar>
          </:secondary>
        </Components.header>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :examples, id: :bleed} = assigns) do
    ~H"""
    <.prose content={
      ~s|Set `bleed` to move the items' inline padding outside the navbar box, so the first and last items start on the content edge of the container the navbar sits in. The inset is the item padding plus its transparent border, and it follows `size`, so the icons stay on that line at every scale.|
    } />
    <.prose content={
      ~s|Use it for a section nav in a header's secondary row, or under a page header, where the items should line up with the brand and the page content. Other navbars keep their padding inside the box. `bleed` only moves the inline edges; the variant, fill, and gap are unchanged.|
    } />

    <.preview {assigns} code={bleed_code()} canvas_class="fl-p-0">
      <div class="fl-w-full fl-bg-subtle fl-p-md">
        <Components.header
          id={"#{@preview_id}-bleed-header"}
          container
          surface="solid"
          sticky={false}
          collapse="never"
          class="fl-rounded-md fl-overflow-hidden"
          style="--fl-header-container-size: 32rem; --fl-header-padding-inline: var(--fl-spacing-md)"
        >
          <:brand>
            <Components.icon name="lucide-box" class="fl-text-toned" /> FlintUI
          </:brand>

          <:secondary>
            <Components.navbar
              bleed
              variant="outlined"
              outline={false}
              label="Documentation sections"
            >
              <Components.navbar_item navigate="/" icon="lucide-square-play" active>
                Overview
              </Components.navbar_item>
              <Components.navbar_item navigate="/api" icon="lucide-square-code">
                API
              </Components.navbar_item>
              <Components.navbar_item navigate="/themes" icon="lucide-palette">
                Themes
              </Components.navbar_item>
            </Components.navbar>
          </:secondary>
        </Components.header>
      </div>
    </.preview>
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="fl-w-full">
      <Components.navbar>
        <Components.navbar_item navigate="/">Home</Components.navbar_item>
        <Components.navbar_item navigate="/components" active>Components</Components.navbar_item>
        <Components.navbar_menu
          id={"#{@parts_id}-menu"}
          label="Resources"
          icon="lucide-book-open"
          open
        >
          <Components.navbar_menu_item navigate="/guides/theming" active>
            Theming
          </Components.navbar_menu_item>
          <Components.navbar_menu_item navigate="/guides/icons">Icons</Components.navbar_menu_item>
        </Components.navbar_menu>
      </Components.navbar>
    </div>
    """
  end

  defp main_code(props) do
    menu_attrs =
      [
        ~s(label="Resources"),
        ~s(icon="lucide-book-open"),
        Snippet.attr("position", props.position, "center"),
        Snippet.flag("open_on_hover", props.open_on_hover)
      ]
      |> Enum.reject(&is_nil/1)
      |> Enum.join(" ")

    Snippet.tag(
      ".navbar",
      [
        Snippet.attr("variant", props.variant, "segmented"),
        Snippet.attr("color", props.color, "neutral"),
        Snippet.attr("size", props.size, "md"),
        Snippet.attr("gap", props.gap, "xs"),
        Snippet.flag("grow", props.grow),
        Snippet.attr("justify", props.justify, "start"),
        Snippet.flag("disabled", props.disabled)
      ],
      """
      <.navbar_item navigate="/">Home</.navbar_item>
      <.navbar_item navigate="/components" active>Components</.navbar_item>
      <.navbar_menu #{menu_attrs}>
        <.navbar_menu_item navigate="/getting-started/introduction">Getting started</.navbar_menu_item>
        <.navbar_menu_item navigate="/guides/theming">Theming</.navbar_menu_item>
        <.navbar_menu_item navigate="/guides/icons">Icons</.navbar_menu_item>
      </.navbar_menu>
      """
    )
  end

  defp edge_code do
    Snippet.tag(
      ".header",
      [
        "container",
        ~s|style="--fl-header-container-size: 32rem; --fl-header-padding-inline: var(--fl-spacing-md)"|
      ],
      """
      <:brand><.icon name="lucide-box" class="fl-text-toned" /> FlintUI</:brand>
      <:secondary>
        <.navbar variant="outlined" outline={false} label="Documentation sections">
          <.navbar_item navigate="/" active>Overview</.navbar_item>
          <.navbar_item navigate="/api">API</.navbar_item>
          <.navbar_item navigate="/themes">Themes</.navbar_item>
        </.navbar>
      </:secondary>
      """
    )
  end

  defp bleed_code do
    Snippet.tag(
      ".header",
      [
        "container",
        ~s|style="--fl-header-container-size: 32rem; --fl-header-padding-inline: var(--fl-spacing-md)"|
      ],
      """
      <:brand><.icon name="lucide-box" class="fl-text-toned" /> FlintUI</:brand>
      <:secondary>
        <.navbar bleed variant="outlined" outline={false} label="Documentation sections">
          <.navbar_item navigate="/" icon="lucide-square-play" active>Overview</.navbar_item>
          <.navbar_item navigate="/api" icon="lucide-square-code">API</.navbar_item>
          <.navbar_item navigate="/themes" icon="lucide-palette">Themes</.navbar_item>
        </.navbar>
      </:secondary>
      """
    )
  end

  defp outlined_code do
    """
    <.navbar variant="outlined" color="primary">
      <.navbar_item navigate="/">Home</.navbar_item>
      <.navbar_item navigate="/components" active>Components</.navbar_item>
      <.navbar_item navigate="/changelog" disabled>Changelog</.navbar_item>
      <.navbar_menu label="Resources" icon="lucide-book-open">
        <.navbar_menu_item navigate="/guides/theming">Theming</.navbar_menu_item>
        <.navbar_menu_item navigate="/guides/icons">Icons</.navbar_menu_item>
        <.navbar_menu_item disabled>API reference</.navbar_menu_item>
      </.navbar_menu>
    </.navbar>
    """
    |> String.trim()
  end
end
