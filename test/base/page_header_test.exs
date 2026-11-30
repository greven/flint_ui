defmodule FlintUI.Base.PageHeaderTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def full(assigns) do
      ~H"""
      <.page_header
        id="page-header"
        title="Dashboard"
        description="Everything happening in your workspace."
        aria_label="Dashboard page"
      >
        <:breadcrumbs class="crumbs-class">Home / Dashboard</:breadcrumbs>
        <:leading class="leading-class"><button type="button">Menu</button></:leading>
        <:meta class="meta-class">Live</:meta>
        <:actions class="actions-class"><button type="button">New</button></:actions>
        <:tabs class="tabs-class">Overview</:tabs>
      </.page_header>
      """
    end

    def minimal(assigns) do
      ~H"""
      <.page_header title="Reports" title_as="h2" as="div" />
      """
    end
  end

  defp render(fun, assigns \\ %{}) do
    render_component(fun, assigns) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="page_header"]))
  defp part(document, name), do: LazyHTML.query(document, ~s([data-part="#{name}"]))

  test "renders a local header with the page header hooks" do
    document = render(&TestComponent.full/1)
    root = root(document)

    assert LazyHTML.tag(root) == ["header"]
    assert LazyHTML.attribute(root, "data-element") == ["page_header"]
    assert LazyHTML.attribute(root, "data-part") == ["root"]
    assert LazyHTML.attribute(root, "id") == ["page-header"]
    assert LazyHTML.attribute(root, "aria-label") == ["Dashboard page"]
  end

  test "renders the title, description, and every slot" do
    document = render(&TestComponent.full/1)

    assert LazyHTML.tag(part(document, "title")) == ["h1"]
    assert LazyHTML.text(part(document, "title")) |> String.trim() == "Dashboard"

    assert LazyHTML.text(part(document, "description")) |> String.trim() ==
             "Everything happening in your workspace."

    assert LazyHTML.text(part(document, "breadcrumbs")) |> String.trim() == "Home / Dashboard"
    assert LazyHTML.text(part(document, "meta")) |> String.trim() == "Live"
    assert LazyHTML.text(part(document, "leading")) |> String.trim() == "Menu"

    assert part(document, "actions") |> LazyHTML.text() |> String.trim() == "New"
    assert LazyHTML.text(part(document, "tabs")) |> String.trim() == "Overview"
  end

  test "merges slot classes onto their regions" do
    document = render(&TestComponent.full/1)

    for {part, class} <- [
          {"breadcrumbs", "crumbs-class"},
          {"leading", "leading-class"},
          {"meta", "meta-class"},
          {"actions", "actions-class"},
          {"tabs", "tabs-class"}
        ] do
      assert part(document, part) |> LazyHTML.attribute("class") == [class]
    end
  end

  test "supports a different root and title element" do
    document = render(&TestComponent.minimal/1)
    root = root(document)

    assert LazyHTML.tag(root) == ["div"]
    assert LazyHTML.attribute(root, "aria-label") == []
    assert LazyHTML.tag(part(document, "title")) == ["h2"]
    assert LazyHTML.text(part(document, "title")) |> String.trim() == "Reports"
    assert part(document, "description") |> LazyHTML.to_html() == ""
    assert part(document, "breadcrumbs") |> LazyHTML.to_html() == ""
  end

  test "declares its type and documented parts" do
    assert %FlintUI.Meta{name: :page_header, type: :layout, status: :draft} =
             FlintUI.Base.PageHeader.meta()

    assert FlintUI.Base.PageHeader.parts_attrs()[:title]
           |> Enum.any?(&(&1.name == "[data-part]" and &1.value == "title"))

    assert FlintUI.Base.PageHeader.parts_attrs()[:tabs]
           |> Enum.any?(&(&1.name == "[data-part]" and &1.value == "tabs"))
  end
end
