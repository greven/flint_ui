defmodule FlintUIDocsWeb.ComponentLiveTest do
  use FlintUIDocsWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  test "components index renders a section per component type", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components")

    assert has_element?(view, "h1", "Components")

    for {type, components} <- FlintUI.Docs.grouped_components() do
      assert has_element?(view, "#components-#{type}", FlintUIDocsWeb.Nav.type_label(type))

      assert has_element?(
               view,
               "#components-#{type} [data-part='actions'] a[href='#components-#{type}']"
             )

      for name <- components, not FlintUIDocsWeb.Nav.sub_component?(name) do
        assert has_element?(view, "#components-#{type} a[href='/components/#{name}']")
      end

      for name <- components, FlintUIDocsWeb.Nav.sub_component?(name) do
        refute has_element?(view, "#components-#{type} a[href='/components/#{name}']")
      end
    end
  end

  test "components index hides sub-components but keeps standalone companions", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components")

    # A part is reached from its parent's page and sidebar entry, not the catalog.
    refute has_element?(view, "main a[href='/components/accordion_item']")
    refute has_element?(view, "main a[href='/components/dropdown_item']")
    assert has_element?(view, "main a[href='/components/accordion']")
    assert has_element?(view, "main a[href='/components/dropdown']")

    # Nested in the sidebar, but a component a reader can start from.
    assert has_element?(view, "main a[href='/components/avatar_group']")
  end

  test "the components section link points at the landing page", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#section-components a[href='/components']")
  end

  test "the header badges carry status, type, and since icons", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(
             view,
             "header [data-element='badge'][data-color='info'] .lucide-badge-check"
           )

    assert has_element?(view, "header [data-element='badge'] .lucide-mouse-pointer-click")
    assert has_element?(view, "header [data-element='badge'] .lucide-calendar-days")

    {:ok, view, _html} = live(conn, ~p"/components/toggle")

    assert has_element?(
             view,
             "header [data-element='badge'][data-color='warning'] .lucide-pencil-ruler"
           )
  end

  test "wide component pages hide the on-this-page rail", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")
    assert has_element?(view, "#on-this-page")

    {:ok, view, _html} = live(conn, ~p"/components/shell")
    refute has_element?(view, "#on-this-page")
    assert has_element?(view, "#component-sections")
  end

  test "the shell preview hides slots from its own checkbox row", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/shell")

    assert has_element?(
             view,
             "#usage-shell-basic-controls div:first-of-type input[name='show_sidebar'][type='checkbox']"
           )

    assert has_element?(view, "#usage-shell-basic [data-part='sidebar']")
    assert has_element?(view, "#usage-shell-basic [data-part='header']")
    refute has_element?(view, "#usage-shell-basic [data-part='aside']")

    view
    |> element("#usage-shell-basic-controls")
    |> render_change(%{"show_sidebar" => "false", "show_aside" => "true"})

    refute has_element?(view, "#usage-shell-basic [data-part='sidebar']")
    assert has_element?(view, "#usage-shell-basic [data-part='header']")
    assert has_element?(view, "#usage-shell-basic [data-part='aside']")
  end

  test "the shell header preview puts sticky on the slot wrapper", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/shell")

    assert has_element?(
             view,
             "#usage-shell-header [data-part='header'].fl-sticky > [data-element='header']:not([data-sticky])"
           )

    view
    |> element("#usage-shell-header-controls")
    |> render_change(%{"sticky_header" => "false"})

    refute has_element?(view, "#usage-shell-header [data-part='header'].fl-sticky")

    assert has_element?(
             view,
             "#usage-shell-header [data-part='header'] > [data-element='header']:not([data-sticky])"
           )
  end

  test "shell previews offer fullscreen", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/shell")

    for id <- [
          "#usage-shell-basic",
          "#usage-shell-header",
          "#usage-shell-inset",
          "#usage-shell-drawer"
        ] do
      assert has_element?(
               view,
               "#{id} [data-preview-fullscreen-controls][phx-hook='FlintUIDocsWeb.Preview.PreviewFullscreen']"
             )

      assert has_element?(
               view,
               "#{id} [data-preview-fullscreen-enter][aria-label='Enter fullscreen']"
             )
    end
  end

  test "component page defaults to the styled tab", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#component-sections-tab-styled[aria-selected='true']")
    assert has_element?(view, "#component-sections-tab-base[aria-selected='false']")
    assert has_element?(view, "#component-sections-panel-styled")
    assert has_element?(view, "#usage-button-basic")
    assert has_element?(view, "#usage-button-basic [data-element='button']")
    assert has_element?(view, "#api")
    assert has_element?(view, "#setup")
    assert has_element?(view, "#usage")
    assert has_element?(view, "#component-sections-panel-base[hidden]")
  end

  test "the component sections are a FlintUI tab list", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#component-sections[data-element='tabs'][data-part='root']")
    assert has_element?(view, "#component-sections[phx-hook='FlintUI.Tabs']")
    assert has_element?(view, "#component-sections [role='tablist']")

    assert has_element?(
             view,
             "#component-sections-tab-base[role='tab'][aria-selected='false'][aria-controls='component-sections-panel-base']"
           )

    assert has_element?(
             view,
             "#component-sections-tab-base[data-tabs-trigger][data-element='button'][data-part='tab'][data-phx-link='patch']"
           )

    assert has_element?(
             view,
             "#component-sections-panel-base[role='tabpanel'][aria-labelledby='component-sections-tab-base']"
           )
  end

  test "the base tab renders the selected moduledoc sections", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button?tab=base")

    assert has_element?(view, "#component-sections-tab-base[aria-selected='true']")
    assert has_element?(view, "#component-sections-panel-base")
    assert has_element?(view, "#overview[data-toc='section'] h2", "Overview")
    assert has_element?(view, "#examples[data-toc='section'] h2", "Examples")
    assert has_element?(view, "#accessibility[data-toc='section'] h2", "Accessibility")
    assert has_element?(view, "#keyboard[data-toc='section'] h2", "Keyboard")
    assert has_element?(view, "#api")
    assert has_element?(view, "#data-attributes")
    refute has_element?(view, "#css-variables")
    assert has_element?(view, "#component-sections-panel-styled[hidden]")
  end

  test "section headings link to their anchors", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#api [data-part='actions'] a[href='#api']")
    assert has_element?(view, "#api #attributes [data-part='actions'] a[href='#attributes']")
    assert has_element?(view, "#api #attributes h3", "Attributes")

    {:ok, base, _html} = live(conn, ~p"/components/button?tab=base")

    assert has_element?(base, "#accessibility [data-part='actions'] a[href='#accessibility']")
    assert has_element?(base, "#accessibility h2", "Accessibility")
    assert has_element?(base, "#keyboard [data-part='actions'] a[href='#keyboard']")
    assert has_element?(base, "#keyboard h2", "Keyboard")
  end

  test "the css tab holds the styling contract tables", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/collapsible?tab=css")

    assert has_element?(view, "#component-sections-tab-css[aria-selected='true']")
    assert has_element?(view, "#component-sections-panel-css")
    assert has_element?(view, "#css-parts")
    assert has_element?(view, "#css-variables")
    assert has_element?(view, "#selectors")
    assert has_element?(view, "#state-selectors")
    refute has_element?(view, "#theme")
    assert has_element?(view, "#css-variables code", "--fl-collapsible-duration")

    assert has_element?(
             view,
             "#state-selectors code",
             ~s([data-element="collapsible"][data-animate])
           )

    refute has_element?(view, "#styling-contract")
    refute has_element?(view, "#setup")
  end

  test "the css tab lists state selectors only for stateful components", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/accordion_item?tab=css")

    assert has_element?(view, "#state-selectors tr", "animating")

    assert has_element?(
             view,
             "#state-selectors code",
             ~s([data-element="accordion_item"][data-state="open"])
           )

    assert has_element?(
             view,
             "#state-selectors code",
             ~s([data-element="accordion_item"][data-animate])
           )

    {:ok, view, _html} = live(conn, ~p"/components/tabs?tab=css")

    assert has_element?(
             view,
             "#state-selectors code",
             ~s([data-element="tabs"] [data-part="tab"][data-state="active"])
           )

    {:ok, view, _html} = live(conn, ~p"/components/badge?tab=css")
    refute has_element?(view, "#state-selectors")
  end

  test "the css tab lists every part with its selector", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/accordion_item?tab=css")

    assert has_element?(
             view,
             "#css-parts-accordion_item[phx-hook='FlintUIDocsWeb.DocsComponents.CssParts'][data-parts-component='accordion_item']"
           )

    assert has_element?(view, "#css-parts [data-parts-canvas] [data-element='accordion_item']")

    assert has_element?(view, "#css-parts [data-parts-canvas] [data-parts-preview][inert]")
    assert has_element?(view, "#css-parts [data-parts-labels]")
    assert has_element?(view, "#css-parts [data-parts-overlay-label-template][hidden]")

    assert has_element?(
             view,
             "#css-parts [data-part-row][data-part-name='panel'][data-part-hook='panel']"
           )

    assert has_element?(
             view,
             "#css-parts [data-part-row] code",
             ~s([data-element="accordion_item"] [data-part="panel"])
           )

    assert has_element?(
             view,
             "#css-parts [data-part-row][data-part-key='header'][data-part-name='trigger']"
           )

    assert has_element?(view, "#css-parts [data-part-row] code", "heading")
  end

  test "both part tables follow the component's anatomy order", %{conn: conn} do
    anatomy =
      ~w(root corner header title description header_actions header_content body section
         footer footer_content footer_actions)

    {:ok, css, _html} = live(conn, ~p"/components/card?tab=css")
    {:ok, base, _html} = live(conn, ~p"/components/card?tab=base")

    # The parts table is the card's anatomy: the order its markup nests the
    # parts in, root first and the header wrapper before its own children. The
    # data-attribute table uses the same order.
    assert part_keys(css, "#css-parts [data-part-row]") == anatomy
    assert part_keys(base, "#data-attributes [data-part-key]") == anatomy

    # A part whose `data-part` hook differs from its name is ordered by its
    # position in the anatomy, not by either name.
    item_anatomy = ~w(root heading header indicator content panel)

    {:ok, css, _html} = live(conn, ~p"/components/accordion_item?tab=css")
    {:ok, base, _html} = live(conn, ~p"/components/accordion_item?tab=base")

    assert part_keys(css, "#css-parts [data-part-row]") == item_anatomy
    assert part_keys(base, "#data-attributes [data-part-key]") == item_anatomy
  end

  test "the css tab folds runtime variables into the public table", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/collapsible?tab=css")

    assert has_element?(
             view,
             "#css-variables tr[data-runtime] code",
             "--_fl-collapsible-height"
           )

    assert has_element?(view, "#css-variables tr[data-runtime]", "runtime")
  end

  test "the css tab lists the component's state hooks", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button?tab=css")

    assert has_element?(
             view,
             "#selectors code",
             ~s|[data-element="button"][data-control][data-disabled]|
           )

    assert has_element?(
             view,
             "#selectors code",
             ~s|[data-element="button"][data-control][data-loading]|
           )

    assert has_element?(
             view,
             "#selectors code",
             ~s|[data-element="button"][data-control][data-pending-submit]|
           )
  end

  test "legacy tabs land on the styled tab", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button?tab=styled")

    assert has_element?(view, "#component-sections-tab-styled[aria-selected='true']")
    assert has_element?(view, "#component-sections-panel-styled")

    {:ok, view, _html} = live(conn, ~p"/components/button?tab=api")

    assert has_element?(view, "#component-sections-tab-styled[aria-selected='true']")
    assert has_element?(view, "#component-sections-panel-styled")
  end

  test "the styled tab merges the generated component API", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#api #attributes")
    assert has_element?(view, "#api #slots")
    refute has_element?(view, "#api #events")
    assert has_element?(view, "#attributes code", "variant")
    assert has_element?(view, "#attributes code", "disabled")
    refute has_element?(view, "#api code", "data-variant")
    assert has_element?(view, "#api a[href='/components/button?tab=base#data-attributes']")
    refute has_element?(view, "#theme")
  end

  test "the styled attributes table lists each name once", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/drawer")

    names =
      view
      |> render()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("#attributes tbody tr > td:first-child > code")
      |> Enum.map(&LazyHTML.text/1)

    assert names == Enum.uniq(names)
  end

  test "the styled API links related components and dependencies", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/avatar")

    assert has_element?(view, "#api #related")
    assert has_element?(view, "#related a[href='/components/avatar_group']", "Avatar Group")
    refute has_element?(view, "#related a[href='/components/avatar']")
    assert has_element?(view, "#dependencies a[href='/components/icon']", "Icon")

    {:ok, view, _html} = live(conn, ~p"/components/indicator")

    assert has_element?(view, "#api #dependencies")
    assert has_element?(view, "#dependencies a[href='/components/badge']", "Badge")
    refute has_element?(view, "#related")
  end

  test "the sidebar nests related components but keeps shared components top-level", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/components/avatar")

    assert has_element?(
             view,
             "[data-part='sidebar'] a[href='/components/avatar'][data-nav-depth='0']"
           )

    assert has_element?(
             view,
             "[data-part='sidebar'] a[href='/components/avatar_group'][data-nav-depth='1']"
           )

    assert has_element?(
             view,
             "[data-part='sidebar'] a[href='/components/avatar_group'] .lucide-corner-down-right"
           )

    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(
             view,
             "[data-part='sidebar'] a[href='/components/group'][data-nav-depth='0']"
           )
  end

  test "sidebar subpages are collapsed until their parent holds the active page", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, ~p"/components")

    refute has_element?(view, "[data-part='sidebar'] [data-nav-group][data-nav-open='true']")

    # A shared component leaves every group closed, but the children stay in the
    # markup so deep links still resolve.
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(
             view,
             "[data-part='sidebar'] [data-nav-group][data-nav-open='false'] [data-nav-row] a[href='/components/dropdown']"
           )

    assert has_element?(
             view,
             "[data-part='sidebar'] [data-nav-group][data-nav-open='false'] [data-nav-panel] a[href='/components/dropdown_item']"
           )

    assert has_element?(
             view,
             "[data-part='sidebar'] [data-nav-group] button[data-nav-toggle][aria-expanded='false'][aria-controls='nav-dropdown-subpages']"
           )

    # The parent page opens its own group.
    {:ok, view, _html} = live(conn, ~p"/components/dropdown")

    assert has_element?(
             view,
             "[data-part='sidebar'] [data-nav-group][data-nav-open='true'] [data-nav-row] a[href='/components/dropdown']"
           )

    assert has_element?(
             view,
             "[data-part='sidebar'] [data-nav-group][data-nav-open='true'] [data-nav-row] a[href='/components/dropdown'][aria-current='page']"
           )

    assert has_element?(
             view,
             "[data-part='sidebar'] [data-nav-group][data-nav-open='true'] button[data-nav-toggle][aria-expanded='true'][aria-controls='nav-dropdown-subpages']"
           )

    # A subpage opens the group that contains it.
    {:ok, view, _html} = live(conn, ~p"/components/dropdown_item")

    assert has_element?(
             view,
             "[data-part='sidebar'] [data-nav-group][data-nav-open='true'] a[href='/components/dropdown_item'][aria-current='page']"
           )
  end

  test "the styled API documents text and icon", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#attributes code", "text")
    assert has_element?(view, "#attributes code", "icon")
  end

  test "text and icon shortcuts render in the usage preview", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#icon [data-element='button'] .lucide-save")
    assert has_element?(view, "#icon [aria-label='More']")
    assert has_element?(view, "#icon", "Save")
  end

  test "the API table folds defaults into descriptions and tooltips values", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#attributes thead th", "Attr")
    assert has_element?(view, "#attributes thead th", "Type")
    assert has_element?(view, "#attributes thead th", "Description")
    refute has_element?(view, "#attributes thead th", "Layer")
    refute has_element?(view, "#attributes thead th", "Default")

    assert has_element?(view, "#attributes tbody tr", "Default:")
    assert has_element?(view, "#attributes tbody tr", "Values:")
    refute has_element?(view, "#attributes tbody tr", "true, false")
    refute has_element?(view, "#attributes tbody tr", "Data attribute:")
    assert has_element?(view, "#attributes tbody tr code", "variant")
    assert has_element?(view, "#attributes tbody tr", "subtle")
    assert has_element?(view, "#attributes tbody tr", "button")
    assert has_element?(view, "#attributes tbody tr", "submit")
    assert has_element?(view, "#attributes tbody tr", "reset")
    assert has_element?(view, "#attributes tbody tr code", "boolean")
    refute has_element?(view, "#attributes tbody tr code", "'true'")
    refute has_element?(view, "#attributes tbody tr code", "string —")
  end

  test "a numeric size documents the number alternative", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/icon")

    assert has_element?(view, "#attributes tbody tr code", "string | number")
    assert has_element?(view, "#attributes tbody tr", "or a number")
    assert has_element?(view, "#attributes tbody tr", "xs | sm | md | lg | xl | number")
  end

  test "the base tab documents base-specific content", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button?tab=base")

    assert has_element?(view, "#examples")
    assert has_element?(view, "#accessibility")
    assert has_element?(view, "#keyboard")
    assert has_element?(view, "#data-attributes")
    assert has_element?(view, "#data-attributes code", "data-element")
    assert has_element?(view, "#data-attributes code", "data-part")
    refute has_element?(view, "#data-attributes code", "[data-element]")
    refute has_element?(view, "#data-attributes code", "[data-part]")
    assert has_element?(view, "#component-sections-panel-base #attributes code", "disabled")
    refute has_element?(view, "#component-sections-panel-base #attributes code", "variant")
  end

  test "base moduledoc examples render code", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button?tab=base")

    assert has_element?(view, "#examples pre.highlight")
    assert has_element?(view, "#keyboard code", "Enter")
    assert has_element?(view, "#keyboard code", "Space")
  end

  test "the keyboard section renders the metadata table without repeating the moduledoc list",
       %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button?tab=base")

    assert has_element?(view, "#keyboard table")
    assert has_element?(view, "#keyboard thead th", "Keys")
    assert has_element?(view, "#keyboard tbody tr", "Activates an action button or a link")
    refute has_element?(view, "#keyboard ul")
  end

  test "a component without keyboard metadata renders its moduledoc prose", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/group?tab=base")

    assert has_element?(view, "#keyboard p", "adds no keyboard interaction of its own")
    refute has_element?(view, "#keyboard table")
  end

  test "collapsible playground wires the hook and disables the trigger", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/collapsible")

    assert has_element?(view, "#usage-collapsible-basic [data-element='collapsible']")
    assert has_element?(view, "#usage-collapsible-basic .border-dashed")

    view
    |> element("#usage-collapsible-basic-controls")
    |> render_change(%{"disabled" => "true"})

    assert has_element?(view, "#usage-collapsible-basic [data-part='trigger'][disabled]")
  end

  test "accordion playground switches layout variants", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/accordion")

    assert has_element?(view, "#usage-accordion-basic-controls select[name='variant']")

    assert has_element?(
             view,
             "#usage-accordion-basic [data-element='accordion'][data-variant='simple']"
           )

    view
    |> element("#usage-accordion-basic-controls")
    |> render_change(%{"variant" => "contained"})

    assert has_element?(
             view,
             "#usage-accordion-basic [data-element='accordion'][data-variant='contained']"
           )
  end

  test "accordion item docs are API-only and link to the accordion", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/accordion_item")

    assert has_element?(view, "a[href='/components/accordion']", "Accordion docs")
    refute has_element?(view, "[data-preview]")
  end

  test "card page renders the generated card", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/card")

    assert has_element?(
             view,
             "#usage-card-basic [data-element='card'][data-variant='solid'][data-body='seamless'][data-orientation='vertical'][data-spacing='md'][data-outline]"
           )

    assert has_element?(view, "#usage-card-basic [data-part='title']", "Starred repositories")
  end

  test "card body control changes the body treatment", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/card")

    assert has_element?(view, "#usage-card-basic [data-element='card'][data-body='seamless']")

    view
    |> element("#usage-card-basic-controls")
    |> render_change(%{"body" => "inset"})

    assert has_element?(view, "#usage-card-basic [data-element='card'][data-body='inset']")
  end

  test "boolean controls render as true/false selects", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/card")

    assert has_element?(
             view,
             "#usage-card-basic-controls select[name='outline'] option[value='true']"
           )

    assert has_element?(
             view,
             "#usage-card-basic-controls select[name='outline'] option[value='false']"
           )

    refute has_element?(view, "#usage-card-basic-controls button[phx-value-key]")
  end

  test "card shadow control toggles the default", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/card")

    assert has_element?(view, "#usage-card-basic [data-element='card'][data-shadow]")

    view
    |> element("#usage-card-basic-controls")
    |> render_change(%{"shadow" => "false"})

    assert has_element?(view, "#usage-card-basic [data-element='card']:not([data-shadow])")
  end

  test "icon page renders a FlintUI icon", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/icon")

    assert has_element?(view, "#usage-icon-basic [data-element='icon']")
  end

  test "flag page renders a FlintUI flag and its controls", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/flag")

    assert has_element?(
             view,
             "#usage-flag-basic [data-element='flag'][data-name='flag-gb'][style*='/images/flags/gb.svg']"
           )

    assert has_element?(view, "#usage-flag-basic-controls select[name='code']")
    assert has_element?(view, "#usage-flag-basic-controls select[name='shape']")
    assert has_element?(view, "#usage-flag-basic-controls select[name='radius']")

    view
    |> element("#usage-flag-basic-controls")
    |> render_change(%{
      "code" => "us",
      "shape" => "square",
      "overlay" => "wave",
      "border" => "true"
    })

    assert has_element?(
             view,
             "#usage-flag-basic [data-element='flag'][data-name='flag-us-square']" <>
               "[data-shape='square'][data-overlay='wave'][data-border]" <>
               "[style*='/images/flags/us-square.svg']"
           )

    view
    |> element("#usage-flag-basic-controls")
    |> render_change(%{"shape" => "round"})

    assert has_element?(
             view,
             "#usage-flag-basic [data-element='flag'][data-name='flag-us-square'][data-shape='round']"
           )

    assert has_element?(
             view,
             "#shapes-flag-shapes [data-element='flag'][data-name='flag-ch-square'][data-shape='round']"
           )

    assert has_element?(
             view,
             "#overlays-flag-overlays [data-element='flag'][data-name='flag-es'][data-overlay='linear'][data-border]"
           )
  end

  test "the icon playground selects from safelisted icons", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/icon")

    assert has_element?(
             view,
             "#usage-icon-basic-controls select[name='name'] option[value='lucide-wifi']"
           )

    view
    |> element("#usage-icon-basic-controls")
    |> render_change(%{"name" => "lucide-wifi"})

    assert has_element?(view, "#usage-icon-basic [data-element='icon'].lucide-wifi")
    assert has_element?(view, "#usage-icon-basic-code", "lucide-wifi")
  end

  test "loading page renders a FlintUI loading indicator", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/loading")

    assert has_element?(view, "#usage-loading [data-element='loading']")
  end

  test "toggle page renders a FlintUI toggle", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/toggle")

    assert has_element?(view, "#usage-toggle-basic [data-element='toggle'][aria-pressed='false']")

    view
    |> element("#usage-toggle-basic-controls")
    |> render_change(%{"toggled" => "true"})

    assert has_element?(view, "#usage-toggle-basic [data-element='toggle'][aria-pressed='true']")
  end

  test "tabs playground can disable the whole list", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/tabs")

    assert has_element?(view, "#usage-tabs-basic [data-element='tabs']:not([data-disabled])")
    assert has_element?(view, "#usage-tabs-basic [role='tablist'] > [role='tab'][tabindex='0']")

    view
    |> element("#usage-tabs-basic-controls")
    |> render_change(%{"disabled" => "true"})

    assert has_element?(view, "#usage-tabs-basic [data-element='tabs'][data-disabled]")
    refute has_element?(view, "#usage-tabs-basic [role='tab']:not([aria-disabled='true'])")
    refute has_element?(view, "#usage-tabs-basic [role='tablist'] > [role='tab'][tabindex='0']")
    assert has_element?(view, "#usage-tabs-basic-code", "disabled")
  end

  test "collapsible page documents keyboard interactions on the base tab", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/collapsible?tab=base")

    assert has_element?(view, "#keyboard")
    assert has_element?(view, "#keyboard code", "Enter")
    assert has_element?(view, "#keyboard code", "Space")
  end

  test "the breadcrumbs separator control offers and applies every separator", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/breadcrumbs")

    assert has_element?(
             view,
             "#usage-breadcrumbs-basic-controls select[name='separator'] option[value='slash']"
           )

    view
    |> element("#usage-breadcrumbs-basic-controls")
    |> render_change(%{"separator" => "slash"})

    assert has_element?(
             view,
             "#usage-breadcrumbs-basic [data-element='breadcrumbs_item'][data-separator='slash']"
           )

    assert has_element?(view, "#usage-breadcrumbs-basic-code", ~s(separator="slash"))
  end

  test "the button page exposes its section controls", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#usage-button-variant-controls select[name='variant']")
    assert has_element?(view, "#usage-button-color-controls select[name='color']")
    assert has_element?(view, "#usage-button-radius-controls select[name='radius']")
    assert has_element?(view, "#disabled [data-element='button']")
    assert has_element?(view, "#disabled a[data-element='button'][aria-disabled='true']")
    assert has_element?(view, "#loading [data-element='button'][data-loading]")
  end

  test "the button inset preview toggles inset", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#usage-button-inset-controls select[name='inset']")
    assert has_element?(view, "#usage-button-inset [data-element='button'][data-inset]")

    view
    |> element("#usage-button-inset-controls")
    |> render_change(%{"inset" => "false"})

    refute has_element?(view, "#usage-button-inset [data-element='button'][data-inset]")
  end

  test "preview controls opt out of password-manager autofill", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/indicator")

    selector =
      "#usage-indicator-label-controls input[name='label']" <>
        "[autocomplete='off'][data-1p-ignore][data-form-type='other'][class*='keeper-ignore']"

    assert has_element?(view, selector)
  end

  test "submitting a text control applies it instead of reloading the page", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/indicator")

    assert has_element?(view, "#usage-indicator-label-controls[phx-submit='preview_change']")

    view
    |> element("#usage-indicator-label-controls")
    |> render_submit(%{"label" => "99"})

    assert has_element?(view, "#usage-indicator-label [data-element='badge']", "99")
  end

  test "the loading playground exposes its controls", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/loading")

    assert has_element?(view, "#usage-loading-controls select[name='variant']")
    assert has_element?(view, "#usage-loading-controls select[name='color']")
    assert has_element?(view, "#usage-loading-controls select[name='size']")
    assert has_element?(view, "#usage-loading-controls input[name='duration']")
    assert has_element?(view, "#usage-loading-controls input[name='weight']")
  end

  test "the preview canvas is solid and glues its controls", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#usage-button-variant [data-preview-canvas].border-solid")
    refute has_element?(view, "#usage-button-variant [data-preview-canvas].border-dashed")
    assert has_element?(view, "#usage-button-variant [data-preview-canvas].rounded-t-lg")
    refute has_element?(view, "#usage-button-variant [data-preview-controls].rounded-b-lg")
    refute has_element?(view, "#usage-button-variant [data-preview-controls].mt-3")
    assert has_element?(view, "#usage-button-variant [data-preview-code].rounded-b-lg")
  end

  test "switching tabs resets the playground to its defaults", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    view
    |> element("#usage-button-variant-controls")
    |> render_change(%{"variant" => "outline"})

    assert has_element?(view, "#usage-button-variant [data-variant='outline']")

    view |> element("#component-sections-tab-base") |> render_click()

    assert has_element?(view, "#component-sections-panel-base")
    refute has_element?(view, "#usage-button-variant [data-variant='outline']")

    view |> element("#component-sections-tab-styled") |> render_click()

    assert has_element?(view, "#usage-button-variant [data-variant='solid']")
  end

  test "the playground code block reflects the current props", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#usage-button-variant-code", "<.button")

    view
    |> element("#usage-button-variant-controls")
    |> render_change(%{"variant" => "solid"})

    assert has_element?(view, "#usage-button-variant-code", ~s(variant="solid"))
  end

  test "the playground code block offers a copy button", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#usage-button-variant-copy[data-copy]")
    assert has_element?(view, "#usage-button-variant-copy .lucide-copy")
    assert has_element?(view, "#usage-button-variant-copy .lucide-check")
  end

  test "select and number controls update the preview", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/loading")
    assert has_element?(view, "#usage-loading [data-element='loading']")

    view
    |> element("#usage-loading-controls")
    |> render_change(%{"variant" => "dots-fade"})

    assert has_element?(
             view,
             "#usage-loading [data-element='loading'][data-variant='dots-fade']"
           )
  end

  test "code blocks are syntax highlighted", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/collapsible")

    assert has_element?(view, "#setup pre.highlight code span")
  end

  test "the code panel is a collapsible disclosure", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    # The interactions example starts collapsed to keep the page compact.
    assert has_element?(
             view,
             "#example-button-interactions-preview-code-collapse[data-state='closed']"
           )

    assert has_element?(view, "#example-button-interactions-preview-code-header", "Expand Code")

    assert has_element?(
             view,
             "#example-button-interactions-preview-code-collapse [data-part='trigger'][aria-expanded='false']"
           )

    assert has_element?(
             view,
             "#example-button-interactions-preview-code-collapse [data-part='content'][hidden]"
           )

    # A default preview starts expanded.
    assert has_element?(view, "#usage-button-basic-code-collapse[data-state='open']")

    assert has_element?(
             view,
             "#usage-button-basic-code-collapse [data-part='trigger'][aria-expanded='true']"
           )

    refute has_element?(
             view,
             "#usage-button-basic-code-collapse [data-part='content'][hidden]"
           )

    assert has_element?(
             view,
             "#icon-code-close[data-code-close][phx-click]",
             "Close Code"
           )

    refute has_element?(view, "#usage-button-basic-code-close")
  end

  test "preview code flavors switch with accessible tabs", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#example-button-interactions-preview-code-tabs[role='tablist']")

    assert has_element?(
             view,
             "#example-button-interactions-preview-code-tab-0[role='tab'][aria-selected='true'][tabindex='0']"
           )

    assert has_element?(
             view,
             "#example-button-interactions-preview-code-tab-1[role='tab'][aria-selected='false'][tabindex='-1']"
           )

    assert has_element?(
             view,
             "#example-button-interactions-preview-code-tabpanel[role='tabpanel'][aria-labelledby='example-button-interactions-preview-code-tab-0']"
           )

    view |> element("#example-button-interactions-preview-code-tab-1") |> render_click()

    assert has_element?(
             view,
             "#example-button-interactions-preview-code-tab-1[aria-selected='true']"
           )

    assert has_element?(
             view,
             "#example-button-interactions-preview-code-tabpanel[aria-labelledby='example-button-interactions-preview-code-tab-1']"
           )

    assert has_element?(view, "#example-button-interactions-preview-code", "def handle_event")
  end

  test "a CSS flavor renders as its own code tab", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#example-button-custom-color-preview-code-tabs[role='tablist']")
    assert has_element?(view, "#example-button-custom-color-preview-code-tab-1", "CSS")

    view |> element("#example-button-custom-color-preview-code-tab-1") |> render_click()

    assert has_element?(
             view,
             "#example-button-custom-color-preview-code",
             ~s([data-element="button"][data-variant="subtle"])
           )
  end

  test "the component page shows a section and type breadcrumb", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    breadcrumb = "nav[aria-label='Breadcrumb']"
    assert has_element?(view, "#{breadcrumb} a[href='/components']", "Components")
    assert has_element?(view, "#{breadcrumb} span", "Action")
  end

  test "component sections and subsections feed the on-this-page outline", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components/button")

    assert has_element?(view, "#on-this-page", "On this page")
    assert has_element?(view, "#api[data-toc='section'] h2", "API")
    assert has_element?(view, "#api #attributes[data-toc='subsection'] h3", "Attributes")

    assert has_element?(
             view,
             "#example-button-interactions [data-part='actions'] a[href='#example-button-interactions']"
           )

    {:ok, base, _html} = live(conn, ~p"/components/button?tab=base")

    assert has_element?(base, "#accessibility[data-toc='section'] h2", "Accessibility")
  end

  test "the components index has no breadcrumb", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/components")

    refute has_element?(view, "nav[aria-label='Breadcrumb']")
  end

  test "unknown component redirects to the components index", %{conn: conn} do
    assert {:error, {:live_redirect, %{to: "/components"}}} = live(conn, ~p"/components/nope")
  end

  test "every component renders its styled, base, and css tabs", %{conn: conn} do
    for name <- FlintUI.components() do
      api_only? = FlintUIDocsWeb.Docs.api_only?(name)

      {:ok, docs, _html} = live(conn, ~p"/components/#{name}")
      assert has_element?(docs, "#component-sections-panel-styled")
      refute has_element?(docs, "#component-sections-panel-styled[hidden]")
      assert has_element?(docs, "#component-sections-panel-base[hidden]")

      unless api_only? do
        assert has_element?(docs, "[data-preview]")
        assert has_element?(docs, "[data-preview] [data-element]")
      end

      assert has_element?(docs, "#api")
      assert has_element?(docs, "#setup")

      {:ok, base, _html} = live(conn, ~p"/components/#{name}?tab=base")
      assert has_element?(base, "#component-sections-panel-base")
      refute has_element?(base, "#component-sections-panel-base[hidden]")
      assert has_element?(base, "#component-sections-panel-styled[hidden]")

      if Enum.any?(FlintUIDocsWeb.Docs.base_groups(name), &(&1.section == :accessibility)) do
        assert has_element?(base, "#accessibility")
      end

      assert has_element?(base, "#api")
      refute has_element?(base, "[data-preview]")

      {:ok, css, _html} = live(conn, ~p"/components/#{name}?tab=css")
      assert has_element?(css, "#component-sections-panel-css")
      refute has_element?(css, "#component-sections-panel-css[hidden]")
      assert has_element?(css, "#css-parts")
      assert has_element?(css, "#css-parts [data-parts-canvas] [data-element]")
      assert has_element?(css, "#css-variables")
      refute has_element?(css, "#theme")
    end
  end

  # The named attribute of every match, in document order.
  defp part_keys(view, selector) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(selector)
    |> LazyHTML.attribute("data-part-key")
  end
end
