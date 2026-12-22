defmodule FlintUI.Base.DropdownHeaderTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.dropdown_header>Account</.dropdown_header>
      """
    end

    def colored(assigns) do
      ~H"""
      <.dropdown_header color="danger">Account</.dropdown_header>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "is a presentational label" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="dropdown_header"])

    assert TestDOM.count(document, ~s(header[data-element="dropdown_header"])) == 1
    assert TestDOM.attr(document, root, "role") == "presentation"
    assert TestDOM.attr(document, root, "data-part") == "header"
    assert TestDOM.empty?(document, ~s(#{root}[data-color]))
    assert TestDOM.text(document, root) =~ "Account"
  end

  test "forwards the semantic color" do
    document = render(&TestComponent.colored/1)

    assert TestDOM.attr(document, ~s([data-element="dropdown_header"]), "data-color") == "danger"
  end
end
