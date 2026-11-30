defmodule FlintUIDocsWeb.TemplatesLiveTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias FlintUIDocsWeb.Templates

  test "template helpers derive URLs and ids from the catalog name" do
    template = Templates.get(:dashboard)

    assert Templates.path(template) == "/templates/dashboard"
    assert Templates.preview_path(template) == "/templates/dashboard/preview"
    assert Templates.stylesheet(template) == "dashboard.css"
    assert Templates.preview_id(template) == "template-dashboard-preview"
    assert Templates.code_id(template) == "template-dashboard-code"
    assert Templates.code_preview_id(template) == "template-dashboard-code-preview"
    assert Templates.install_command(template) =~ "mix flint.add shell page_header"
    assert Templates.css_import(template) =~ ~s(@import "./templates/dashboard.css";)
  end

  test "templates index lists the dashboard template", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/templates")

    assert has_element?(view, "#template-card-dashboard[href='/templates/dashboard']")
    assert has_element?(view, "#template-card-dashboard", "Dashboard")
    assert has_element?(view, "#how-templates-work")
  end

  test "dashboard template renders the shell, sidebar, and page header", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/templates/dashboard")

    assert has_element?(
             view,
             "#template-dashboard-preview [data-element='shell'][data-template='dashboard']"
           )

    assert has_element?(
             view,
             "#template-dashboard-preview [data-element='navlist'][aria-label='Main']"
           )

    assert has_element?(
             view,
             "#template-dashboard-preview [data-element='navlist_item'] a[href='/']",
             "Home"
           )

    assert has_element?(
             view,
             "#template-dashboard-preview [data-element='page_header'] h1",
             "Dashboard"
           )

    assert has_element?(
             view,
             "#template-dashboard-preview [phx-hook='FlintUIDocsWeb.InertLinks.InertLinks']"
           )

    assert has_element?(view, "#template-dashboard-code")
    assert has_element?(view, "#template-dashboard-code-preview")
  end

  test "code preview switches between the template and its styles", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/templates/dashboard")

    html =
      view
      |> element("#template-dashboard-code-preview [role='tab']", "Styles")
      |> render_click()

    assert html =~ "Dashboard template"
    assert has_element?(view, "#template-dashboard-code-preview")
  end

  test "blocks page renders the composition recipes", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/templates/blocks")

    assert has_element?(view, "#block-workspace-switcher")
    assert has_element?(view, "#block-user-menu")
    assert has_element?(view, "#block-empty-state")
    assert has_element?(view, "#block-empty-state", "No projects yet")
  end

  test "the full preview renders the template without the docs shell", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/templates/dashboard/preview")

    assert has_element?(view, "#template-dashboard[data-element='shell']")

    assert has_element?(
             view,
             "#template-preview-links[phx-hook='FlintUIDocsWeb.InertLinks.InertLinks']"
           )

    refute has_element?(view, "#docs-shell")
  end

  test "unknown templates redirect to the index", %{conn: conn} do
    assert {:error, {:live_redirect, %{to: "/templates"}}} = live(conn, ~p"/templates/unknown")
  end
end
