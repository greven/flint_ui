defmodule FlintUI.Base.DropdownSeparatorTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.dropdown_separator />
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.dropdown_separator class="extra" data-role="test" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a static separator with the dropdown_separator hooks" do
    document = render(&TestComponent.default/1)

    selector = ~s([data-element="dropdown_separator"])
    assert TestDOM.count(document, selector) == 1
    assert TestDOM.attr(document, selector, "role") == "separator"
    assert TestDOM.attr(document, selector, "data-part") == "separator"
  end

  test "forwards global attributes" do
    document = render(&TestComponent.with_rest/1)

    selector = ~s([data-element="dropdown_separator"])
    assert TestDOM.attr(document, selector, "data-role") == "test"
    assert "extra" in TestDOM.classes(document, selector)
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.with_rest/1, ["class", "data-role"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)

      PartsContract.assert_emitted_declared(FlintUI.Base.DropdownSeparator, document,
        ignore: ignore
      )
    end
  end
end
