defmodule FlintUI.Base.MenuMarkTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.menu_mark id="mark" data-role="test" />
      """
    end

    def custom_part(assigns) do
      ~H"""
      <.menu_mark data-part="toggle-icon" data-default="" />
      """
    end

    def bare(assigns) do
      ~H"""
      <.menu_mark />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a decorative mark with three bars" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="menu_mark"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "aria-hidden") == "true"
    assert TestDOM.count(document, ~s([data-part="bar"])) == 3
  end

  test "forwards global attributes" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="menu_mark"])

    assert TestDOM.attr(document, root, "id") == "mark"
    assert TestDOM.attr(document, root, "data-role") == "test"
  end

  test "lets a composing component override the part name" do
    document = render(&TestComponent.custom_part/1)
    root = ~s([data-element="menu_mark"])

    assert TestDOM.attr(document, root, "data-part") == "toggle-icon"
    assert TestDOM.attr(document, root, "data-default") == ""
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.bare/1, []},
      {&TestComponent.default/1, ["id", "data-role"]},
      {&TestComponent.custom_part/1, ["data-default"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.MenuMark, document, ignore: ignore)
    end
  end
end
