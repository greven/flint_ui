defmodule FlintUIDocsWeb.Docs.Navlist do
  @moduledoc false

  use FlintUIDocsWeb.Docs.Page, component: :navlist

  alias FlintUIDocsWeb.Components

  @impl true
  def base_docs, do: :all

  @impl true
  def sections do
    [
      %{tab: :styled, section: :usage, id: :basic, title: "Usage"},
      %{
        tab: :styled,
        section: :usage,
        id: :size,
        title: "Size",
        controls: [
          %{key: :size, type: :select, default: "md", label: "Size", values: ~w(sm md lg)}
        ]
      },
      %{tab: :styled, section: :usage, id: :group_variant, title: "Group appearance"},
      %{tab: :styled, section: :usage, id: :icon_only, title: "Icon-only rail"}
    ]
  end

  @impl true
  def render_section(%{section: :usage, id: :basic} = assigns) do
    ~H"""
    <.prose content="A navlist stacks links vertically. Add `rail` for a vertical indicator line, use `navlist_group` to label a section, and mark the current page with `active` on the item." />
    <.prose content="Set `disabled` on an item to render it as non-focusable text, even when it has a destination." />
    <.preview {assigns} code={usage_code()}>
      <Components.navlist label="Documentation" rail>
        <Components.navlist_group label="Overview" icon="lucide-book-open" collapsible={false}>
          <Components.navlist_item navigate="/getting-started/introduction" active>
            Introduction
          </Components.navlist_item>
          <Components.navlist_item navigate="/getting-started/installation">
            Installation
          </Components.navlist_item>
          <Components.navlist_item navigate="/getting-started/migration" disabled>
            Migration
          </Components.navlist_item>
        </Components.navlist_group>

        <Components.navlist_group label="Guides" icon="lucide-palette" open>
          <Components.navlist_item navigate="/guides/theming">Theming</Components.navlist_item>
          <Components.navlist_item navigate="/guides/icons">Icons</Components.navlist_item>
        </Components.navlist_group>
      </Components.navlist>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :size} = assigns) do
    ~H"""
    <.prose content={
      ~s|`size` scales the rows together: height, padding, gap, label size, and icon size. `md` is the default; use `sm` for dense sidebars and `lg` when the nav is the primary wayfinding surface.|
    } />

    <.preview :let={props} {assigns} code={&size_code/1}>
      <div class="fl-w-full fl-max-w-xs">
        <Components.navlist label="Navigation" size={props.size}>
          <Components.navlist_item icon="lucide-house" navigate="/">Home</Components.navlist_item>
          <Components.navlist_item icon="lucide-inbox" navigate="/inbox">
            Inbox
          </Components.navlist_item>
          <Components.navlist_item icon="lucide-settings" navigate="/settings">
            Settings
          </Components.navlist_item>
        </Components.navlist>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :group_variant} = assigns) do
    ~H"""
    <.prose content={
      ~s|A group header is a section label by default. Set `variant="label"` for a sentence-case label, or `variant="nav"` to render it like a nav item for a collapsible branch or a favorites group. The group still owns its nested list and rail.|
    } />
    <.prose content={
      ~s|Put a trailing control in `:action`; it renders beside the header rather than inside the trigger, so a kebab menu stays valid on a collapsible group. Set `divider` to draw a top rule and add section spacing between groups.|
    } />

    <.preview {assigns} code={group_variant_code()}>
      <div class="fl-w-full fl-max-w-xs">
        <Components.navlist label="Navigation">
          <Components.navlist_item icon="lucide-house" navigate="/">Home</Components.navlist_item>

          <Components.navlist_group label="Favorites" variant="nav" icon="lucide-star" open>
            <Components.navlist_item navigate="/marketing">Marketing site</Components.navlist_item>
            <Components.navlist_item navigate="/android">Android app</Components.navlist_item>
          </Components.navlist_group>

          <Components.navlist_group label="Workspace" variant="label" divider collapsible={false}>
            <:action>
              <Components.button
                variant="ghost"
                size="xs"
                square
                icon="lucide-ellipsis"
                aria-label="Workspace actions"
              />
            </:action>
            <Components.navlist_item icon="lucide-folder" navigate="/projects">
              Projects
            </Components.navlist_item>
            <Components.navlist_item icon="lucide-users" navigate="/teams">
              Teams
            </Components.navlist_item>
          </Components.navlist_group>
        </Components.navlist>
      </div>
    </.preview>
    """
  end

  def render_section(%{section: :usage, id: :icon_only} = assigns) do
    ~H"""
    <.prose content={
      ~s|Set `icon_only` on the navlist to hide top-level labels and center their icons. Give each item an `aria-label` for its accessible name and a `tooltip` for the pointer label; the tooltip is attached to the icon, not the link.|
    } />

    <.preview {assigns} code={icon_only_code()}>
      <div
        class="fl-rounded-md fl-border fl-border-default fl-bg-surface fl-p-xs"
        style="inline-size: 3.5rem"
      >
        <Components.navlist label="Main" icon_only>
          <Components.navlist_item
            icon="lucide-house"
            navigate="/"
            active
            aria-label="Home"
            tooltip="Home"
          />
          <Components.navlist_item
            icon="lucide-inbox"
            navigate="/inbox"
            aria-label="Inbox"
            tooltip="Inbox"
          />
          <Components.navlist_item
            icon="lucide-settings"
            navigate="/settings"
            aria-label="Settings"
            tooltip="Settings"
          />
        </Components.navlist>
      </div>
    </.preview>
    """
  end

  @impl true
  def parts_demo(assigns) do
    ~H"""
    <div class="fl-w-full fl-max-w-xs">
      <Components.navlist label="Documentation" rail>
        <Components.navlist_group label="Overview" icon="lucide-book-open" collapsible={false}>
          <Components.navlist_item navigate="/getting-started/introduction" active>
            Introduction
          </Components.navlist_item>
          <Components.navlist_item navigate="/getting-started/installation">
            Installation
          </Components.navlist_item>
          <Components.navlist_item navigate="/getting-started/migration" disabled>
            Migration
          </Components.navlist_item>
        </Components.navlist_group>

        <Components.navlist_group id={"#{@parts_id}-group"} label="Guides" icon="lucide-palette" open>
          <Components.navlist_item navigate="/guides/theming">Theming</Components.navlist_item>
          <Components.navlist_item navigate="/guides/icons">Icons</Components.navlist_item>
        </Components.navlist_group>
      </Components.navlist>
    </div>
    """
  end

  defp size_code(props) do
    ~s|<.navlist label="Navigation" size="#{props.size}">
      <.navlist_item icon="lucide-house" navigate="/">Home</.navlist_item>
      <.navlist_item icon="lucide-inbox" navigate="/inbox">Inbox</.navlist_item>
      <.navlist_item icon="lucide-settings" navigate="/settings">Settings</.navlist_item>
    </.navlist>|
  end

  defp icon_only_code do
    """
    <.navlist label="Main" icon_only>
      <.navlist_item icon="lucide-house" navigate="/" active aria-label="Home" tooltip="Home" />
      <.navlist_item icon="lucide-inbox" navigate="/inbox" aria-label="Inbox" tooltip="Inbox" />
      <.navlist_item icon="lucide-settings" navigate="/settings" aria-label="Settings" tooltip="Settings" />
    </.navlist>
    """
    |> String.trim()
  end

  defp group_variant_code do
    """
    <.navlist label="Navigation">
      <.navlist_item icon="lucide-house" navigate="/">Home</.navlist_item>

      <.navlist_group label="Favorites" variant="nav" icon="lucide-star" open>
        <.navlist_item navigate="/marketing">Marketing site</.navlist_item>
        <.navlist_item navigate="/android">Android app</.navlist_item>
      </.navlist_group>

      <.navlist_group label="Workspace" variant="label" divider collapsible={false}>
        <:action>
          <.button variant="ghost" size="xs" square icon="lucide-ellipsis" aria-label="Workspace actions" />
        </:action>
        <.navlist_item icon="lucide-folder" navigate="/projects">Projects</.navlist_item>
        <.navlist_item icon="lucide-users" navigate="/teams">Teams</.navlist_item>
      </.navlist_group>
    </.navlist>
    """
    |> String.trim()
  end

  defp usage_code do
    """
    <.navlist label="Documentation" rail>
      <.navlist_group label="Overview" icon="lucide-book-open" collapsible={false}>
        <.navlist_item navigate="/getting-started/introduction" active>
          Introduction
        </.navlist_item>
        <.navlist_item navigate="/getting-started/installation">Installation</.navlist_item>
        <.navlist_item navigate="/getting-started/migration" disabled>Migration</.navlist_item>
      </.navlist_group>

      <.navlist_group label="Guides" icon="lucide-palette" open>
        <.navlist_item navigate="/guides/theming">Theming</.navlist_item>
        <.navlist_item navigate="/guides/icons">Icons</.navlist_item>
      </.navlist_group>
    </.navlist>
    """
  end
end
