defmodule FlintUI.Base.PageSectionTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def full(assigns) do
      ~H"""
      <.page_section
        id="orders"
        title="Recent orders"
        headline="Workspace"
        description="The last seven days."
      >
        <:leading><span>W</span></:leading>
        <:actions><button type="button">Export</button></:actions>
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

    def classed(assigns) do
      ~H"""
      <.page_section title="Recent orders">
        <:leading class="lead"><span>W</span></:leading>
        <:actions class="actions"><button type="button">Export</button></:actions>
        <p>Rows</p>
      </.page_section>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a section named by its title" do
    document = render(&TestComponent.full/1)
    root = ~s([data-element="page_section"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "id") == "orders"

    title_id = TestDOM.attr(document, ~s([data-part="title"]), "id")
    assert TestDOM.attr(document, root, "aria-labelledby") == title_id
  end

  test "renders the headline, title, description, leading, actions, and body" do
    document = render(&TestComponent.full/1)

    assert TestDOM.text(document, ~s([data-part="headline"])) == "Workspace"
    assert TestDOM.text(document, ~s([data-part="title"])) == "Recent orders"
    assert TestDOM.text(document, ~s([data-part="description"])) == "The last seven days."
    assert TestDOM.text(document, ~s([data-part="leading"])) == "W"
    assert TestDOM.text(document, ~s([data-part="actions"])) == "Export"
    assert TestDOM.text(document, ~s([data-part="body"])) == "Rows"
  end

  test "supports a nested heading level via title_as" do
    document = render(&TestComponent.minimal/1)

    title = TestDOM.query(document, ~s([data-part="title"]))
    assert LazyHTML.tag(title) == ["h3"]
    assert TestDOM.text(document, ~s([data-part="title"])) == "Activity"
    assert TestDOM.empty?(document, ~s([data-part="headline"]))
    assert TestDOM.empty?(document, ~s([data-part="description"]))
  end

  test "every rendered part attribute is declared in the schema" do
    # Slot regions render class="" when the slot carries no class.
    scenarios = [
      {&TestComponent.full/1, ["class"]},
      {&TestComponent.minimal/1, []},
      {&TestComponent.classed/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.PageSection, document, ignore: ignore)
    end
  end
end
