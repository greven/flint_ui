defmodule FlintUI.Base.PageHeaderTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def full(assigns) do
      ~H"""
      <.page_header
        id="page-header"
        title="Dashboard"
        description="Everything happening in your workspace."
        aria_label="Dashboard page"
      >
        <:breadcrumbs class="crumbs">Home / Dashboard</:breadcrumbs>
        <:leading class="lead"><button type="button">Menu</button></:leading>
        <:meta class="meta">Live</:meta>
        <:actions class="actions"><button type="button">New</button></:actions>
        <:tabs class="tabs">Overview</:tabs>
      </.page_header>
      """
    end

    def minimal(assigns) do
      ~H"""
      <.page_header title="Reports" title_as="h2" as="div" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a header root with the page_header hooks" do
    document = render(&TestComponent.full/1)
    root = TestDOM.element(document, "page_header")

    assert LazyHTML.tag(root) == ["header"]
    assert TestDOM.attr(document, ~s([data-element="page_header"]), "data-part") == "root"
    assert TestDOM.attr(document, ~s([data-element="page_header"]), "id") == "page-header"

    assert TestDOM.attr(document, ~s([data-element="page_header"]), "aria-label") ==
             "Dashboard page"
  end

  test "renders the title, description, and all slots" do
    document = render(&TestComponent.full/1)

    assert LazyHTML.tag(TestDOM.part(document, "title")) == ["h1"]
    assert TestDOM.text(document, ~s([data-part="title"])) == "Dashboard"

    assert TestDOM.text(document, ~s([data-part="description"])) ==
             "Everything happening in your workspace."

    assert TestDOM.text(document, ~s([data-part="breadcrumbs"])) == "Home / Dashboard"
    assert TestDOM.text(document, ~s([data-part="meta"])) == "Live"
    assert TestDOM.text(document, ~s([data-part="leading"])) == "Menu"
    assert TestDOM.text(document, ~s([data-part="actions"])) == "New"
    assert TestDOM.text(document, ~s([data-part="tabs"])) == "Overview"
  end

  test "merges slot classes onto their regions" do
    document = render(&TestComponent.full/1)

    assert TestDOM.attr(document, ~s([data-part="breadcrumbs"]), "class") == "crumbs"
    assert TestDOM.attr(document, ~s([data-part="leading"]), "class") == "lead"
    assert TestDOM.attr(document, ~s([data-part="meta"]), "class") == "meta"
    assert TestDOM.attr(document, ~s([data-part="actions"]), "class") == "actions"
    assert TestDOM.attr(document, ~s([data-part="tabs"]), "class") == "tabs"
  end

  test "supports a different root and title element" do
    document = render(&TestComponent.minimal/1)
    root = TestDOM.element(document, "page_header")

    assert LazyHTML.tag(root) == ["div"]
    assert TestDOM.attr(document, ~s([data-element="page_header"]), "aria-label") == nil
    assert LazyHTML.tag(TestDOM.part(document, "title")) == ["h2"]
    assert TestDOM.text(document, ~s([data-part="title"])) == "Reports"
    assert TestDOM.empty?(document, ~s([data-part="description"]))
    assert TestDOM.empty?(document, ~s([data-part="breadcrumbs"]))
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.full/1, ["class"]},
      {&TestComponent.minimal/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.PageHeader, document, ignore: ignore)
    end
  end
end
