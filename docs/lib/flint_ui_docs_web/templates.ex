defmodule FlintUIDocsWeb.Templates do
  @moduledoc """
  The templates catalog.

  Each entry describes a full application layout built from FlintUI
  components. Templates are docs content, not library components: the markup,
  CSS, and any hooks are copied into the host app.

  A template's `:name` is its single public identifier. It becomes the URL slug
  (`/templates/<name>`), the stylesheet name (`<name>.css`), and the prefix for
  the preview and code DOM ids. Keep it kebab-case and make the template's
  `data-template` attribute and stylesheet scope match it. Adding an entry here
  is enough for the route and the sidebar; the module, template directory, and
  stylesheet provide the content.
  """

  alias FlintUIDocsWeb.Templates.Dashboard

  @templates [
    %{
      id: :dashboard,
      name: "dashboard",
      title: "Dashboard",
      category: "Application",
      description:
        "A sidebar-first application shell with grouped navigation, a page header, and a user menu.",
      summary:
        "The classic app layout: a full-height sidebar, a local page header, and a content canvas. The sidebar collapses into a drawer on small screens.",
      features: [
        %{
          title: "Sidebar-first shell",
          body:
            "A full-height navigation rail with a brand, a main nav, a grouped Workspace section, and pinned support links."
        },
        %{
          title: "Page header with user menu",
          body:
            "A local header above the content, with a page title and an avatar menu that opens on click."
        },
        %{
          title: "Responsive by default",
          body:
            "Below the `md` breakpoint the sidebar becomes a drawer with a toggle in the page header."
        },
        %{
          title: "Theme-aware",
          body:
            "Built on FlintUI tokens, so it follows the active theme and color scheme without hard-coded colors."
        }
      ],
      tags: ["Sidebar", "App shell", "Responsive"],
      components: ~w(shell page_header page_content navlist navlist_group navlist_item avatar
        dropdown dropdown_header dropdown_item dropdown_separator icon button),
      module: Dashboard,
      view: :dashboard
    }
  ]

  @doc "Every template, in catalog order."
  def all, do: @templates

  @doc "Fetches a template by its URL name or id."
  def get(name) when is_binary(name), do: Enum.find(all(), &(&1.name == name))
  def get(id) when is_atom(id), do: Enum.find(all(), &(&1.id == id))

  @doc "The show route for a template."
  def path(template), do: "/templates/#{template.name}"

  @doc "The full-page preview route for a template."
  def preview_path(template), do: path(template) <> "/preview"

  @doc "The stylesheet copied alongside the template."
  def stylesheet(template), do: "#{template.name}.css"

  @doc "The DOM id of the embedded preview."
  def preview_id(template), do: "template-#{template.name}-preview"

  @doc "The DOM id of the code section."
  def code_id(template), do: "template-#{template.name}-code"

  @doc "The DOM id of the code-only preview."
  def code_preview_id(template), do: code_id(template) <> "-preview"

  @doc "The `mix flint.add` command for the components a template uses."
  def install_command(template), do: "mix flint.add " <> Enum.join(template.components, " ")

  @doc "The stylesheet import shown in the setup steps."
  def css_import(template) do
    "@import \"./flint.css\";\n@import \"./templates/#{stylesheet(template)}\";"
  end

  @doc "The sidebar pages for the templates section."
  def nav_pages, do: Enum.map(all(), &%{id: &1.id, label: &1.title, path: path(&1)})

  @doc "Renders the template component for the given catalog entry."
  def render(template, assigns \\ %{}) do
    apply(template.module, template.view, [assigns])
  end

  @doc "The copyable code panels for a template."
  def code_flavors(template) do
    [
      %{label: "Template", lang: :heex, code: template.module.source()},
      %{label: "Styles", lang: :css, code: template.module.css()}
    ]
  end
end
