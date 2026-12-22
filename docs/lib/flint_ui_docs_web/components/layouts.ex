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

  attr :show_sidebar, :boolean, default: true

  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <.shell id="docs-shell" layout="app" surface="transparent" container>
      <:header class="fl-sticky fl-top-0 fl-z-20">
        <.site_header />
      </:header>

      <main>
        {render_slot(@inner_block)}
      </main>
    </.shell>

    <.flash_group flash={@flash} />
    """
  end

  @doc false

  attr :surface, :string, values: ~w(solid soft strong transparent), default: "solid"
  attr :outline, :boolean, default: true
  attr :container, :boolean, default: true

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
end
