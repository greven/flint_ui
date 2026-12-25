defmodule FlintUIDocsWeb.ComponentLiveTest do
  use FlintUIDocsWeb.ConnCase

  import Phoenix.LiveViewTest

  alias FlintUIDocs.{ComponentExamples, MarkdownRenderer}

  test "the catalog publishes only Button and its navigation", %{conn: conn} do
    {:ok, view, html} = live(conn, "/docs/components")

    assert has_element?(view, "main h1", "Components")
    assert has_element?(view, "#component-button[data-component=\"button\"]")
    assert has_element?(view, "#component-button h2", "Button")
    refute html =~ "/docs/components/modal"

    assert has_element?(
             view,
             ~s(#guide-navigation a[href="/docs/components"][aria-current="page"])
           )

    assert has_element?(view, ~s(#guide-navigation a[href="/docs/components/button"]))
  end

  test "Docs renders the curated canonical outline without reference tables", %{conn: conn} do
    {:ok, view, html} = live(conn, "/docs/components/button")

    assert has_element?(view, "main h1", "Button")
    assert has_element?(view, "[data-component-document=\"button\"]")

    assert has_element?(
             view,
             "[data-component-document=\"button\"] [data-element=\"prose\"][data-prose] h2#module-usage"
           )

    assert has_element?(view, ~s(a[data-tab="docs"][aria-current="page"]))

    for selector <- [
          "h2#module-usage",
          "h3#module-basic",
          "h3#module-actions-and-links",
          "h3#module-loading-and-disabled",
          "h3#module-slots-and-triggers",
          "h2#module-examples",
          "h3#module-icon-only",
          "h3#module-button-group",
          "h3#module-custom-color",
          "h2#module-accessibility",
          "h2#module-keyboard"
        ] do
      assert has_element?(view, selector)
    end

    for prop <- ~w(variant color size radius pill square wide justify depth inset uppercase) do
      refute has_element?(view, "h3#module-#{prop}")
    end

    assert has_element?(view, ~s(table[data-reference="keyboard"]))
    refute html =~ "flint:example"
    refute has_element?(view, ~s(table[data-reference="attrs"]))
    refute has_element?(view, ~s(table[data-reference="parts"]))

    keyboard_ids =
      html
      |> LazyHTML.from_document()
      |> LazyHTML.query("h2#module-keyboard")
      |> LazyHTML.attribute("id")

    assert keyboard_ids == ["module-keyboard"]

    code =
      html
      |> LazyHTML.from_document()
      |> LazyHTML.query("pre code")
      |> LazyHTML.text()

    assert code =~ "phx-click"
    assert code =~ "Save options"
    assert code =~ "#1D72FE"

    assert has_element?(
             view,
             "#example-button-actions-and-links pre.lumis code.language-heex span.l-line"
           )
  end

  test "unregistered marked examples keep only their static fence", %{conn: conn} do
    {:ok, view, html} = live(conn, "/docs/components/button")

    assert has_element?(
             view,
             "#example-button-icon-only[data-example-id=\"button-icon-only\"]"
           )

    assert has_element?(view, "#example-button-icon-only [data-element=\"prose\"] pre code")
    refute has_element?(view, "[data-enhancement=\"button-icon-only\"]")
    refute html =~ "flint:example"
  end

  test "basic playground derives controls and matches the canonical default", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button")

    assert has_element?(view, "#example-button-basic [data-enhancement=\"button-basic\"]")

    assert has_element?(
             view,
             "#example-button-basic [data-element=\"prose\"].docs-dynamic-code code"
           )

    refute has_element?(view, "[data-element=\"prose\"] [data-demo=\"button-basic\"]")

    for control <- ~w(variant color size radius pill) do
      assert has_element?(view, "#button-basic-controls [data-control=\"#{control}\"]")
    end

    assert has_element?(
             view,
             "#button-basic-demo[data-variant=\"surface\"][data-color=\"neutral\"][data-size=\"md\"][data-radius=\"md\"]"
           )

    refute has_element?(view, "#button-basic-demo[data-pill]")

    assert element_tokens(view, "#example-button-basic .docs-dynamic-code code") ==
             canonical_tokens("button-basic")
  end

  test "basic playground updates the demo and snippet and preserves props", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button")

    render_basic_change(view, %{"variant" => "solid", "pill" => "true"})

    assert has_element?(view, "#button-basic-demo[data-variant=\"solid\"][data-pill]")
    assert has_element?(view, "#button-basic-icon-demo[data-variant=\"solid\"][data-pill]")

    expected =
      """
      <.button variant="solid" pill>Save</.button>
      <.button icon="lucide-plus" variant="solid" pill>New item</.button>
      """
      |> String.trim()

    assert element_tokens(view, "#example-button-basic .docs-dynamic-code code") ==
             rendered_code_tokens(expected)

    view |> element(~s(a[data-tab="api"])) |> render_click()
    assert_patch(view, "/docs/components/button?tab=api")

    view |> element(~s(a[data-tab="docs"])) |> render_click()
    assert_patch(view, "/docs/components/button")

    assert has_element?(view, "#button-basic-demo[data-variant=\"solid\"][data-pill]")

    assert element_tokens(view, "#example-button-basic .docs-dynamic-code code") ==
             rendered_code_tokens(expected)
  end

  test "basic playground supports validated custom colors", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button")

    render_basic_change(view, %{
      "variant" => "solid",
      "color_preset" => "custom",
      "color_custom" => "#1D72FE"
    })

    assert has_element?(view, ~s(#button-basic-demo[style*="#1D72FE"]))

    tokens = element_tokens(view, "#example-button-basic .docs-dynamic-code code")
    assert Enum.any?(tokens, fn {_class, text} -> text == "variant" end)
    assert Enum.any?(tokens, fn {_class, text} -> text == "#1D72FE" end)

    render_basic_change(view, %{
      "variant" => "solid",
      "color_preset" => "custom",
      "color_custom" => "not-a-color"
    })

    assert element_tokens(view, "#example-button-basic .docs-dynamic-code code") == tokens
  end

  test "actions and links demonstrate disabled semantics and keep the static fence", %{
    conn: conn
  } do
    {:ok, view, _html} = live(conn, "/docs/components/button")

    assert has_element?(view, "#example-button-actions-and-links pre code")
    refute has_element?(view, "#button-actions-save-demo[disabled]")
    assert has_element?(view, "#button-actions-link-demo[href]")

    view
    |> form("#button-actions-and-links-controls", %{
      "example_id" => "button-actions-and-links",
      "disabled" => "true"
    })
    |> render_change()

    assert has_element?(view, "#button-actions-save-demo[disabled]")

    assert has_element?(
             view,
             "#button-actions-link-demo[aria-disabled=\"true\"][tabindex=\"0\"][role=\"link\"]"
           )

    refute has_element?(view, "#button-actions-link-demo[href]")

    view
    |> form("#button-actions-and-links-controls", %{
      "example_id" => "button-actions-and-links",
      "disabled" => "false"
    })
    |> render_change()

    refute has_element?(view, "#button-actions-save-demo[disabled]")
    assert has_element?(view, "#button-actions-link-demo[href]")
    refute has_element?(view, "#button-actions-link-demo[aria-disabled]")

    code = element_text(view, "#example-button-actions-and-links pre code")
    assert code =~ "navigate"
    assert code =~ ~s(~p"/settings")
    assert code =~ "Settings"
  end

  test "slots and triggers use their canonical initial prop and update the snippet", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button")

    assert has_element?(view, "#button-slots-trigger-demo [data-part=\"indicator\"]")

    assert element_tokens(view, "#example-button-slots-and-triggers .docs-dynamic-code code") ==
             canonical_tokens("button-slots-and-triggers")

    view
    |> form("#button-slots-and-triggers-controls", %{
      "example_id" => "button-slots-and-triggers",
      "trigger" => "false"
    })
    |> render_change()

    refute has_element?(view, "#button-slots-trigger-demo [data-part=\"indicator\"]")

    tokens = element_tokens(view, "#example-button-slots-and-triggers .docs-dynamic-code code")

    assert element_text(view, "#example-button-slots-and-triggers .docs-dynamic-code code") =~
             "Filters"

    refute Enum.any?(tokens, fn {_class, text} -> text == "trigger" end)
    assert has_element?(view, "#button-slots-leading-demo", "New item")
  end

  test "pending save enhances its marker and preserves state and static fallback", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button")

    assert has_element?(view, "#example-button-pending-save pre code")

    assert has_element?(
             view,
             "#example-button-pending-save [data-enhancement=\"button-pending-save\"]"
           )

    refute has_element?(view, "#button-pending-save-demo[data-loading]")
    assert element_text(view, "#button-pending-save-status") == ""

    view |> element("#button-pending-save-demo") |> render_click()

    assert has_element?(view, "#button-pending-save-demo[data-loading]")
    assert element_text(view, "#button-pending-save-status") == "Saving…"
    assert has_element?(view, "#button-pending-save-toggle", "Mark complete")

    # The server guards activation too; the browser is not the only authority.
    view |> element("#button-pending-save-demo") |> render_click()
    assert has_element?(view, "#button-pending-save-demo[data-loading]")

    view |> element(~s(a[data-tab="api"])) |> render_click()
    assert_patch(view, "/docs/components/button?tab=api")

    view |> element(~s(a[data-tab="docs"])) |> render_click()
    assert_patch(view, "/docs/components/button")
    assert has_element?(view, "#button-pending-save-demo[data-loading]")

    view |> element("#button-pending-save-toggle") |> render_click()

    refute has_element?(view, "#button-pending-save-demo[data-loading]")
    assert element_text(view, "#button-pending-save-status") == ""
    assert has_element?(view, "#button-pending-save-toggle", "Simulate saving")

    html = render(view)
    refute html =~ "flint:example"

    code =
      html
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("#example-button-pending-save pre code")
      |> LazyHTML.text()

    assert code =~ "loading"
    assert code =~ "@saving"
    assert code =~ "phx-click"
    assert code =~ "Save"
  end

  test "API combines styled props, forwarded base attrs, and all slots", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button?tab=api")

    assert has_element?(view, ~s(a[data-tab="api"][aria-current="page"]))
    assert has_element?(view, ~s(#api-panel[data-layer="component"]))
    assert has_element?(view, "#base-api-toggle[aria-pressed=\"false\"]", "Base only")

    assert has_element?(
             view,
             ~s(table[data-reference="attrs"][data-layer="component"] tr[data-attr="variant"][data-origin="styled"])
           )

    assert has_element?(
             view,
             ~s(table[data-reference="attrs"][data-layer="component"] tr[data-attr="disabled"][data-origin="base"])
           )

    assert has_element?(
             view,
             ~s(table[data-reference="attrs"][data-layer="component"] tr[data-attr="loading"][data-origin="base"])
           )

    assert has_element?(
             view,
             ~s(table[data-reference="slots"][data-layer="component"] tr[data-slot="inner_block"][data-required="false"][data-origin="base"])
           )

    assert has_element?(
             view,
             ~s(table[data-reference="slots"][data-layer="component"] tr[data-slot="leading"][data-origin="styled"])
           )

    assert has_element?(
             view,
             ~s(table[data-reference="slots"][data-layer="component"] tr[data-slot="indicator"][data-origin="base"])
           )
  end

  test "Base only switches to the exact headless API and back", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button?tab=api")

    view |> element("#base-api-toggle") |> render_click()
    assert_patch(view, "/docs/components/button?tab=api&layer=base")

    assert has_element?(view, ~s(#api-panel[data-layer="base"]))
    assert has_element?(view, "#base-api-toggle[aria-pressed=\"true\"]", "Show component API")

    for attr <- ~w(disabled loading rest trigger type) do
      assert has_element?(
               view,
               ~s(table[data-reference="attrs"][data-layer="base"] tr[data-attr="#{attr}"][data-origin="base"])
             )
    end

    for attr <- ~w(variant icon text) do
      refute has_element?(view, ~s(table[data-reference="attrs"] tr[data-attr="#{attr}"]))
    end

    assert has_element?(
             view,
             ~s(table[data-reference="slots"][data-layer="base"] tr[data-slot="inner_block"][data-required="true"])
           )

    assert has_element?(view, ~s(table[data-reference="slots"] tr[data-slot="indicator"]))
    refute has_element?(view, ~s(table[data-reference="slots"] tr[data-slot="leading"]))
    refute has_element?(view, ~s(table[data-reference="slots"] tr[data-slot="trailing"]))

    view |> element("#base-api-toggle") |> render_click()
    assert_patch(view, "/docs/components/button?tab=api")

    assert has_element?(view, ~s(#api-panel[data-layer="component"]))
    assert has_element?(view, ~s(tr[data-attr="variant"]))

    assert has_element?(
             view,
             ~s(tr[data-slot="inner_block"][data-required="false"])
           )
  end

  test "CSS keeps parts, hooks, states, variables, and theme metadata together", %{conn: conn} do
    {:ok, view, html} = live(conn, "/docs/components/button?tab=css")

    assert has_element?(view, ~s(a[data-tab="css"][aria-current="page"]))

    for reference <- ["parts", "part-attrs", "prop-hooks", "states", "styled-css-vars"] do
      assert has_element?(view, ~s(table[data-reference="#{reference}"]))
    end

    assert has_element?(view, ~s(tr[data-prop="variant"]))
    assert has_element?(view, "[data-reference-section=\"theme\"]")
    assert has_element?(view, "[data-theme-primitives]", "control")
    assert html =~ "data-variant"
    assert html =~ "--fl-control-color"

    refute has_element?(view, ~s(table[data-reference="attrs"]))
    refute has_element?(view, ~s(table[data-reference="slots"]))
    refute has_element?(view, ~s(table[data-reference="keyboard"]))
  end

  test "tab links patch between panels and preserve deep links", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button")

    view |> element(~s(a[data-tab="api"])) |> render_click()
    assert_patch(view, "/docs/components/button?tab=api")
    assert has_element?(view, "#api-panel")

    view |> element(~s(a[data-tab="css"])) |> render_click()
    assert_patch(view, "/docs/components/button?tab=css")
    assert has_element?(view, "#css-panel")

    view |> element(~s(a[data-tab="docs"])) |> render_click()
    assert_patch(view, "/docs/components/button")
    assert has_element?(view, "#docs-panel")
  end

  test "unknown tab and layer params fall back to Docs and the component API", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button?tab=unknown&layer=unknown")

    assert has_element?(view, "#docs-panel")
    refute has_element?(view, "#api-panel")
    refute has_element?(view, "#css-panel")
  end

  test "relations to components outside the pilot are plain text", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components/button")

    assert has_element?(view, ~s([data-relation="related"]), "Group")
    assert has_element?(view, ~s([data-relation="dependencies"]), "Icon")
    refute has_element?(view, ~s(a[href="/docs/components/group"]))
    refute has_element?(view, ~s(a[href="/docs/components/icon"]))
  end

  test "catalog navigation renders the component page", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/components")

    {:ok, destination, _html} =
      view
      |> element(~s(#component-button a[href="/docs/components/button"]))
      |> render_click()
      |> follow_redirect(conn, "/docs/components/button")

    assert has_element?(destination, "main h1", "Button")
    assert has_element?(destination, "#docs-panel")
  end

  test "component routes outside the pilot and legacy URLs are not published", %{conn: conn} do
    for path <- [
          "/docs/components/modal",
          "/docs/components/not-a-component",
          "/components",
          "/components/button"
        ] do
      assert %{status: 404} = get(conn, path)
    end
  end

  defp render_basic_change(view, overrides) do
    params =
      Map.merge(
        %{
          "example_id" => "button-basic",
          "variant" => "surface",
          "color_preset" => "neutral",
          "color_custom" => "",
          "size" => "md",
          "radius" => "md",
          "pill" => "false"
        },
        overrides
      )

    view
    |> form("#button-basic-controls", params)
    |> render_change()
  end

  defp canonical_tokens(example_id) do
    {:ok, document} = FlintUI.Docs.Component.fetch(:button)

    block =
      Enum.find(ComponentExamples.blocks(document), fn block ->
        block.type == :example and block.id == example_id
      end)

    code_tokens(block.html, "pre code")
  end

  defp rendered_code_tokens(code) do
    code
    |> MarkdownRenderer.render_code("heex")
    |> code_tokens("pre code")
  end

  defp element_tokens(view, selector) do
    view
    |> render()
    |> code_tokens(selector)
  end

  defp code_tokens(html, selector) do
    tokens =
      html
      |> LazyHTML.from_fragment()
      |> LazyHTML.query(selector)
      |> LazyHTML.query("span")
      |> Enum.reject(fn span -> LazyHTML.query(span, "span") |> Enum.count() > 1 end)
      |> Enum.map(fn span -> {LazyHTML.attribute(span, "class"), LazyHTML.text(span)} end)

    assert tokens != []
    tokens
  end

  defp element_text(view, selector) do
    view
    |> render()
    |> LazyHTML.from_fragment()
    |> LazyHTML.query(selector)
    |> LazyHTML.text()
    |> String.trim()
  end
end
