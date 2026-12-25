defmodule FlintUIDocsWeb.GuideLiveTest do
  use FlintUIDocsWeb.ConnCase

  import Phoenix.LiveViewTest

  alias FlintUI.Docs.Guides

  test "root and documentation indexes redirect to Introduction", %{conn: conn} do
    for path <- ["/", "/docs", "/docs/getting-started"] do
      response = get(conn, path)
      assert redirected_to(response) == "/docs/getting-started/introduction"
    end
  end

  test "every manifest route renders its guide and active navigation", %{conn: conn} do
    for guide <- Guides.all() do
      assert String.starts_with?(guide.route, "/docs/")
      {:ok, view, _html} = live(conn, guide.route)

      assert has_element?(view, "main h1", guide.title)
      assert has_element?(view, "#guide-navigation")

      assert has_element?(
               view,
               ~s(#guide-navigation a[href="#{guide.route}"][aria-current="page"])
             )
    end
  end

  test "navigation contains the manifest groups and the Themes destination", %{conn: conn} do
    {:ok, guide} = Guides.fetch("introduction")
    {:ok, view, _html} = live(conn, guide.route)

    for {group, ids} <- Guides.groups() do
      assert has_element?(view, ~s(#guide-navigation section[data-nav-group="#{group}"]))

      for id <- ids do
        {:ok, linked_guide} = Guides.fetch(id)

        assert has_element?(
                 view,
                 ~s(#guide-navigation a[href="#{linked_guide.route}"])
               )
      end
    end

    assert has_element?(view, ~s(a[href="/docs/themes"]))
  end

  test "Quickstart keeps the static example and increments the live counter", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/getting-started/quickstart")

    assert has_element?(
             view,
             "#example-counter-basic [data-element=\"prose\"][data-prose] pre code"
           )

    refute has_element?(view, "[data-element=\"prose\"] [data-live-example=\"counter-basic\"]")

    assert has_element?(
             view,
             ~s(#example-counter-basic [data-live-example="counter-basic"])
           )

    assert has_element?(view, "#counter-value", "Count: 0")

    view |> element("#counter-increment") |> render_click()

    assert has_element?(view, "#counter-value", "Count: 1")
  end

  test "Forms keeps its static example and filters errors for unused fields", %{conn: conn} do
    {:ok, view, html} = live(conn, "/docs/guides/forms")

    assert has_element?(view, "#example-form-validation-basic pre code")

    assert has_element?(
             view,
             ~s(#example-form-validation-basic [data-live-example="form-validation-basic"])
           )

    refute has_element?(view, "#account_email[aria-invalid]")
    refute has_element?(view, "#account_password[aria-invalid]")
    refute html =~ "flint:example"

    render_hook(
      view,
      "validate",
      form_params(%{
        "email" => "invalid",
        "password" => "",
        "_unused_password" => ""
      })
    )

    assert has_element?(view, "#account_email[aria-invalid=\"true\"]")
    refute has_element?(view, "#account_password[aria-invalid]")

    errors = element_text(view, "#forms-validation-demo [data-part=\"error\"]")
    assert errors =~ "must include @"
    refute errors =~ "at least 8 characters"

    render_form_change(view, %{"email" => "person@example.com", "password" => "short"})

    assert has_element?(view, "#account_password[aria-invalid=\"true\"]")

    assert element_text(view, "#forms-validation-demo [data-part=\"error\"]") =~
             "must be at least 8 characters"

    render_form_change(view, %{
      "email" => "person@example.com",
      "password" => "long-enough"
    })

    refute has_element?(view, "#forms-validation-demo [aria-invalid]")
    refute has_element?(view, "#forms-validation-demo [data-part=\"error\"]")
    assert element_text(view, "#forms-validation-status") == "Looks good"
  end

  test "Forms submit reports invalid and valid outcomes", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/guides/forms")

    render_form_submit(view, %{"email" => "", "password" => "short"})

    assert element_text(view, "#forms-validation-status") == "Fix the errors above"
    assert has_element?(view, "#account_email[aria-invalid=\"true\"]")
    assert has_element?(view, "#account_password[aria-invalid=\"true\"]")

    render_form_submit(view, %{
      "email" => "person@example.com",
      "password" => "long-enough"
    })

    assert element_text(view, "#forms-validation-status") == "Account created"
    refute has_element?(view, "#forms-validation-demo [aria-invalid]")
  end

  test "navigation renders the destination guide", %{conn: conn} do
    {:ok, view, _html} = live(conn, "/docs/getting-started/introduction")

    {:ok, destination, _html} =
      view
      |> element(~s(#guide-navigation a[href="/docs/getting-started/installation"]))
      |> render_click()
      |> follow_redirect(conn, "/docs/getting-started/installation")

    assert has_element?(destination, "main h1", "Installation")
    assert has_element?(destination, "h2#1-add-the-dependencies")
  end

  test "legacy and unknown documentation URLs are not published", %{conn: conn} do
    legacy_routes = Enum.map(Guides.all(), &String.replace_prefix(&1.route, "/docs", ""))

    paths =
      legacy_routes ++
        [
          "/getting-started",
          "/themes?preset=abc",
          "/docs/guides/not-a-guide",
          "/guides/not-a-guide"
        ]

    for path <- paths do
      assert %{status: 404} = get(conn, path)
    end
  end

  defp render_form_change(view, account) do
    view
    |> form("#forms-validation-demo", form_params(account))
    |> render_change()
  end

  defp render_form_submit(view, account) do
    view
    |> form("#forms-validation-demo", form_params(account))
    |> render_submit()
  end

  defp form_params(account) do
    %{"example_id" => "form-validation-basic", "account" => account}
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
