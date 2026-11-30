defmodule FlintUI.Base.PageSectionTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def full(assigns) do
      ~H"""
      <.page_section
        id="orders"
        title="Recent orders"
        headline="Workspace"
        description="The last seven days."
      >
        <:leading class="leading-class"><span>W</span></:leading>
        <:actions class="actions-class"><button type="button">Export</button></:actions>
        <p>Rows</p>
      </.page_section>
      """
    end

    def minimal(assigns) do
      ~H"""
      <.page_section title="Activity" title_as="h3">
        <p>Rows</p>
      </.page_section>
      """
    end
  end

  defp render(fun, assigns \\ %{}) do
    render_component(fun, assigns) |> LazyHTML.from_fragment()
  end

  defp root(document), do: LazyHTML.query(document, ~s([data-element="page_section"]))
  defp part(document, name), do: LazyHTML.query(document, ~s([data-part="#{name}"]))

  test "renders a section named by its title" do
    document = render(&TestComponent.full/1)
    root = root(document)

    assert LazyHTML.tag(root) == ["section"]
    assert LazyHTML.attribute(root, "data-element") == ["page_section"]
    assert LazyHTML.attribute(root, "data-part") == ["root"]
    assert LazyHTML.attribute(root, "id") == ["orders"]
    assert LazyHTML.attribute(root, "aria-labelledby") == ["orders-title"]
    assert part(document, "title") |> LazyHTML.attribute("id") == ["orders-title"]
  end

  test "renders the headline, title, description, leading, actions, and body" do
    document = render(&TestComponent.full/1)

    assert LazyHTML.text(part(document, "headline")) |> String.trim() == "Workspace"
    assert LazyHTML.tag(part(document, "title")) == ["h2"]
    assert LazyHTML.text(part(document, "title")) |> String.trim() == "Recent orders"

    assert LazyHTML.text(part(document, "description")) |> String.trim() == "The last seven days."
    assert LazyHTML.text(part(document, "leading")) |> String.trim() == "W"
    assert LazyHTML.text(part(document, "actions")) |> String.trim() == "Export"
    assert LazyHTML.text(part(document, "body")) |> String.trim() == "Rows"
  end

  test "merges slot classes onto the leading and actions regions" do
    document = render(&TestComponent.full/1)

    assert part(document, "leading") |> LazyHTML.attribute("class") == ["leading-class"]
    assert part(document, "actions") |> LazyHTML.attribute("class") == ["actions-class"]
  end

  test "keeps the header row before the body in the DOM" do
    document = render(&TestComponent.full/1)

    order =
      document
      |> LazyHTML.query(~s([data-part="header"], [data-part="body"]))
      |> Enum.map(&LazyHTML.attribute(&1, "data-part"))
      |> List.flatten()

    assert order == ["header", "body"]
  end

  test "supports a nested heading level and generates the naming ids" do
    document = render(&TestComponent.minimal/1)
    root = root(document)
    root_id = root |> LazyHTML.attribute("id") |> List.first()

    assert LazyHTML.tag(part(document, "title")) == ["h3"]
    assert LazyHTML.text(part(document, "title")) |> String.trim() == "Activity"
    assert LazyHTML.attribute(root, "aria-labelledby") == ["#{root_id}-title"]
    assert part(document, "title") |> LazyHTML.attribute("id") == ["#{root_id}-title"]
    assert part(document, "headline") |> LazyHTML.to_html() == ""
    assert part(document, "description") |> LazyHTML.to_html() == ""
    assert part(document, "leading") |> LazyHTML.to_html() == ""
    assert part(document, "actions") |> LazyHTML.to_html() == ""
  end

  test "declares its type and documented parts" do
    assert %FlintUI.Meta{name: :page_section, type: :layout, status: :draft} =
             FlintUI.Base.PageSection.meta()

    assert FlintUI.Base.PageSection.parts_attrs()[:root]
           |> Enum.any?(&(&1.name == "aria-labelledby"))

    for part <- [:headline, :leading, :body] do
      assert FlintUI.Base.PageSection.parts_attrs()[part]
             |> Enum.any?(&(&1.name == "[data-part]" and &1.value == to_string(part)))
    end
  end
end
