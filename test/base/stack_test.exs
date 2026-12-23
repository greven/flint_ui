defmodule FlintUI.Base.StackTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def plain(assigns) do
      ~H"""
      <.stack>
        <p>First</p>
        <p>Second</p>
      </.stack>
      """
    end

    def section(assigns) do
      ~H"""
      <.stack as="section" aria-labelledby="intro-title">
        <h2 id="intro-title">Intro</h2>
      </.stack>
      """
    end

    def attributed(assigns) do
      ~H"""
      <.stack id="actions" role="group" aria-label="Actions" data-testid="stack">
        <p>First</p>
      </.stack>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a plain root container with the stack hooks" do
    document = render(&TestComponent.plain/1)

    root = ~s([data-element="stack"])
    assert TestDOM.count(document, root) == 1
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "role") == nil
  end

  test "renders the inner block" do
    document = render(&TestComponent.plain/1)

    assert TestDOM.count(document, ~s([data-element="stack"] p)) == 2
    assert TestDOM.text(document, ~s([data-element="stack"])) =~ "First"
    assert TestDOM.text(document, ~s([data-element="stack"])) =~ "Second"
  end

  test "renders the element chosen by as" do
    document = render(&TestComponent.section/1)

    root = TestDOM.query(document, ~s([data-element="stack"]))
    assert LazyHTML.tag(root) == ["section"]
    assert TestDOM.attr(document, ~s([data-element="stack"]), "aria-labelledby") == "intro-title"
  end

  test "forwards rest attributes to the root" do
    document = render(&TestComponent.attributed/1)

    root = ~s([data-element="stack"])
    assert TestDOM.attr(document, root, "id") == "actions"
    assert TestDOM.attr(document, root, "role") == "group"
    assert TestDOM.attr(document, root, "aria-label") == "Actions"
    assert TestDOM.attr(document, root, "data-testid") == "stack"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.plain/1, []},
      {&TestComponent.section/1, ["aria-labelledby"]},
      {&TestComponent.attributed/1, ["id", "role", "aria-label", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Stack, document, ignore: ignore)
    end
  end
end
