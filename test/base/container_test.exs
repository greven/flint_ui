defmodule FlintUI.Base.ContainerTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.container>
        <p>First</p>
        <p>Second</p>
      </.container>
      """
    end

    def as_section(assigns) do
      ~H"""
      <.container as="section" id="intro" role="region" aria-labelledby="intro-title" class="custom">
        <h2 id="intro-title">Intro</h2>
      </.container>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a div root with the container hooks by default" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="container"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.count(document, "#{root}") == 1
    # Verify it's a div by checking there's no role (generic container)
    assert TestDOM.attr(document, root, "role") == nil
  end

  test "renders the inner block" do
    document = render(&TestComponent.default/1)

    assert TestDOM.text(document, ~s([data-element="container"])) =~ "First"
    assert TestDOM.text(document, ~s([data-element="container"])) =~ "Second"
  end

  test "renders the element chosen by as and forwards rest attributes" do
    document = render(&TestComponent.as_section/1)
    root = ~s([data-element="container"])

    assert TestDOM.attr(document, root, "id") == "intro"
    assert TestDOM.attr(document, root, "role") == "region"
    assert TestDOM.attr(document, root, "aria-labelledby") == "intro-title"
    assert TestDOM.attr(document, root, "class") == "custom"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.as_section/1, ["id", "role", "aria-labelledby", "class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Container, document, ignore: ignore)
    end
  end
end
