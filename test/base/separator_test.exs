defmodule FlintUI.Base.SeparatorTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def plain(assigns) do
      ~H"""
      <.separator id="rule" />
      """
    end

    def labelled(assigns) do
      ~H"""
      <.separator orientation="vertical" id="rule">or</.separator>
      """
    end

    def decorative(assigns) do
      ~H"""
      <.separator decorative orientation="vertical" id="rule" />
      """
    end

    def thematic(assigns) do
      ~H"""
      <.separator as="hr" id="rule" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a structural separator on a div by default" do
    document = render(&TestComponent.plain/1)

    root = ~s([data-element="separator"])
    assert TestDOM.count(document, root) == 1
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-orientation") == "horizontal"
    assert TestDOM.attr(document, root, "role") == "separator"
    assert TestDOM.attr(document, root, "aria-orientation") == nil
    assert TestDOM.attr(document, root, "tabindex") == nil
    assert TestDOM.empty?(document, ~s([data-part="content"]))
  end

  test "renders slot content and marks a vertical separator" do
    document = render(&TestComponent.labelled/1)

    root = ~s([data-element="separator"])
    assert TestDOM.attr(document, root, "data-orientation") == "vertical"
    assert TestDOM.attr(document, root, "aria-orientation") == "vertical"
    assert TestDOM.text(document, ~s([data-part="content"])) == "or"
  end

  test "decorative drops the role and aria-orientation" do
    document = render(&TestComponent.decorative/1)

    root = ~s([data-element="separator"])
    assert TestDOM.attr(document, root, "role") == "none"
    assert TestDOM.attr(document, root, "aria-orientation") == nil
    assert TestDOM.attr(document, root, "data-orientation") == "vertical"
  end

  test "renders the root element chosen by as" do
    document = render(&TestComponent.thematic/1)

    root = TestDOM.query(document, ~s([data-element="separator"]))
    assert LazyHTML.tag(root) == ["hr"]
    assert TestDOM.attr(document, ~s([data-element="separator"]), "role") == "separator"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.plain/1, ["id"]},
      {&TestComponent.labelled/1, ["id"]},
      {&TestComponent.decorative/1, ["id"]},
      {&TestComponent.thematic/1, ["id"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Separator, document, ignore: ignore)
    end
  end
end
