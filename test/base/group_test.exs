defmodule FlintUI.Base.GroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.group>
        <.button>Copy</.button>
        <.button>Paste</.button>
      </.group>
      """
    end

    def vertical(assigns) do
      ~H"""
      <.group orientation="vertical">
        <.button>Copy</.button>
      </.group>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.group label="Text formatting">
        <.button>Copy</.button>
      </.group>
      """
    end

    def toolbar(assigns) do
      ~H"""
      <.group role="toolbar" label="Text formatting">
        <.button>Copy</.button>
      </.group>
      """
    end

    def as_section(assigns) do
      ~H"""
      <.group as="section" label="Tools">
        <.button>Copy</.button>
      </.group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="group"])

  test "renders a root container with the group hooks" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @selector) == 1
    assert TestDOM.attr(document, @selector, "data-part") == "root"
    assert TestDOM.attr(document, @selector, "data-orientation") == "horizontal"
    assert TestDOM.count(document, ~s(#{@selector} [data-element="button"])) == 2
  end

  test "reports a vertical orientation" do
    document = render(&TestComponent.vertical/1)

    assert TestDOM.attr(document, @selector, "data-orientation") == "vertical"
  end

  test "is a plain container with no role by default" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, @selector, "role") == nil
    assert TestDOM.attr(document, @selector, "aria-label") == nil
  end

  test "a label exposes a named group" do
    document = render(&TestComponent.labelled/1)

    assert TestDOM.attr(document, @selector, "role") == "group"
    assert TestDOM.attr(document, @selector, "aria-label") == "Text formatting"
  end

  test "an explicit role wins over the labelled default" do
    document = render(&TestComponent.toolbar/1)

    assert TestDOM.attr(document, @selector, "role") == "toolbar"
    assert TestDOM.attr(document, @selector, "aria-label") == "Text formatting"
  end

  test "chooses the root element with the as attribute" do
    document = render(&TestComponent.as_section/1)

    root = TestDOM.query(document, @selector)
    assert LazyHTML.tag(root) == ["section"]
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.vertical/1, []},
      {&TestComponent.labelled/1, []},
      {&TestComponent.toolbar/1, ["role"]},
      {&TestComponent.as_section/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Group, document, ignore: ignore)
    end
  end
end
