defmodule FlintUIDocsWeb.Layouts do
  @moduledoc """
  This module holds layouts and related functionality
  used by your application.
  """
  use FlintUIDocsWeb, :html

  # Embed all files in layouts/* within this module.
  # The default root.html.heex file contains the HTML
  # skeleton of your application, namely HTML headers
  # and other static content.
  embed_templates("layouts/*")

  @doc """
  Renders your app layout.

  This function is typically invoked from every template,
  and it often contains your application menu, sidebar,
  or similar.

  ## Examples

      <Layouts.app flash={@flash}>
        <h1>Content</h1>
      </Layouts.app>

  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://phoenix.hexdocs.pm/scopes.html)"

  attr :container, :boolean, default: true
  attr :current_path, :string, default: nil
  attr :show_sidebar, :boolean, default: true

  slot :inner_block, required: true

  def app(assigns) do
    assigns =
      assigns
      |> assign(:breadcrumbs, breadcrumb_trail(assigns))

    ~H"""
    <.shell
      id="docs-shell"
      layout="page"
      surface="transparent"
      sidebar_label="Navigation"
      container={@container}
    >
      <:header class="fl-sticky fl-top-0 fl-z-20">
        <.site_header container={@container} nav_toggle="docs-shell-sidebar">
          <:actions>
            <.link navigate={~p"/docs/components"} class="fl-text-sm fl-font-medium fl-text-toned">
              Components
            </.link>
            <.link navigate={~p"/themes"} class="fl-text-sm fl-font-medium fl-text-toned">
              Themes
            </.link>
            <.link navigate={~p"/playground/shell"} class="fl-text-sm fl-font-medium fl-text-toned">
              Playground
            </.link>
          </:actions>
        </.site_header>
      </:header>

      <:sidebar :if={@show_sidebar}>
        <.guide_nav current_path={@current_path} />
      </:sidebar>

      {render_slot(@inner_block)}
    </.shell>

    <.flash_group flash={@flash} />
    """
  end

  attr :current_path, :string, default: nil

  defp guide_nav(assigns) do
    assigns = assign(assigns, :groups, navigation_groups())

    ~H"""
    <nav id="guide-navigation" aria-label="Documentation" class="fl-stack fl-gap-lg fl-p-lg">
      <%= for {group, guides} <- @groups do %>
        <section data-nav-group={group} class="fl-stack fl-gap-sm">
          <h2 class="fl-text-xs fl-font-semibold fl-text-muted">{group}</h2>
          <ul class="fl-stack fl-gap-xs">
            <%= for guide <- guides do %>
              <li>
                <.link
                  navigate={guide.route}
                  class={nav_link_class(@current_path == guide.route)}
                  aria-current={if(@current_path == guide.route, do: "page")}
                >
                  {guide.title}
                </.link>
              </li>
            <% end %>
          </ul>
        </section>
      <% end %>
    </nav>
    """
  end

  # TODO: Replace with our FlintUIDocsWeb.Nav logic
  defp navigation_groups do
    guides = FlintUI.Docs.Guides.all()
    groups = guides |> Enum.map(& &1.group) |> Enum.uniq()

    guide_groups =
      Enum.map(groups, fn group ->
        {group, Enum.filter(guides, &(&1.group == group))}
      end)

    component_links =
      [%{title: "Overview", route: "/docs/components"}] ++
        Enum.map(FlintUIDocs.Components.all(), fn component ->
          %{title: component.title, route: FlintUIDocs.Components.route(component.id)}
        end)

    guide_groups ++ [{"Components", component_links}]
  end

  defp nav_link_class(active?) do
    [
      "docs-nav-link",
      "fl-block",
      "fl-rounded-md",
      "fl-px-sm",
      "fl-py-sm",
      "fl-text-sm",
      active? && "active"
    ]
  end

  @doc false

  attr :surface, :string, values: ~w(solid soft strong transparent), default: "solid"
  attr :outline, :boolean, default: true
  attr :container, :boolean, default: false

  attr :nav_toggle, :string,
    default: nil,
    doc:
      "The shell sidebar drawer id to open from a menu button shown below the collapse breakpoint."

  slot :actions, doc: "Content for the end of the header, such as primary actions." do
    attr :class, :any, doc: "Additional classes for the actions region wrapper."
  end

  def site_header(assigns) do
    ~H"""
    <.header
      class="docs-header"
      surface={@surface}
      outline={@outline}
      container={@container}
    >
      <:brand>
        <.button
          :if={@nav_toggle}
          icon={FlintUI.Icons.icon_name(:menu)}
          aria-label="Open navigation"
          square
          size="sm"
          class="lg:fl-hidden"
          data-drawer-toggle={@nav_toggle}
        />
        <.link navigate={~p"/"} class="fl-flex fl-items-center fl-gap-2">
          <span class="fl-font-semibold fl-tracking-tight">FlintUI</span>
        </.link>
      </:brand>
      <:actions :if={@actions != []} class={site_header_slot_class(@actions)}>
        {render_slot(@actions)}
      </:actions>
    </.header>
    """
  end

  defp site_header_slot_class([slot | _]), do: Map.get(slot, :class)
  defp site_header_slot_class(_), do: nil

  defp breadcrumb_trail(%{section: nil}), do: []
  defp breadcrumb_trail(%{section: :components, active: nil}), do: []

  defp breadcrumb_trail(%{section: :components, active: active}) do
    FlintUIDocsWeb.Nav.breadcrumbs(:components, active)
  end

  defp breadcrumb_trail(%{section: section, page: page}) do
    FlintUIDocsWeb.Nav.breadcrumbs(section, page)
  end

  defp breadcrumb_trail(_), do: []
end
