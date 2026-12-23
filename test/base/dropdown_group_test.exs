defmodule FlintUI.Base.DropdownGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.dropdown_group label="Session">
        <button>Log out</button>
      </.dropdown_group>
      """
    end

    def aria_label(assigns) do
      ~H"""
      <.dropdown_group aria-label="Actions">Item</.dropdown_group>
      """
    end

    def caller_wins(assigns) do
      ~H"""
      <.dropdown_group label="Label" aria-label="Caller">Item</.dropdown_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "is a named group" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="dropdown_group"])

    assert TestDOM.attr(document, root, "role") == "group"
    assert TestDOM.attr(document, root, "data-part") == "group"
    assert TestDOM.attr(document, root, "aria-label") == "Session"
    assert TestDOM.text(document, root) =~ "Log out"
  end

  test "accepts aria-label directly" do
    document = render(&TestComponent.aria_label/1)

    assert TestDOM.attr(document, ~s([data-element="dropdown_group"]), "aria-label") == "Actions"
  end

  test "a caller aria-label wins over label" do
    document = render(&TestComponent.caller_wins/1)

    assert TestDOM.attr(document, ~s([data-element="dropdown_group"]), "aria-label") == "Caller"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.aria_label/1, []},
      {&TestComponent.caller_wins/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.DropdownGroup, document, ignore: ignore)
    end
  end
end
