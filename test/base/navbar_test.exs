defmodule FlintUI.Base.NavbarTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.navbar>
        <.navbar_item navigate="/">Home</.navbar_item>
        <.navbar_item navigate="/projects" active>Projects</.navbar_item>
      </.navbar>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.navbar label="Site">
        <.navbar_item navigate="/">Home</.navbar_item>
      </.navbar>
      """
    end

    def overflow(assigns) do
      ~H"""
      <.navbar disabled loop={false} scrollable fadable>
        <.navbar_item navigate="/">Home</.navbar_item>
      </.navbar>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a labelled navigation landmark around an unordered list" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="navbar"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "aria-label") == "Primary"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Navbar"
    assert TestDOM.attr(document, root, "data-loop") == "true"
    assert TestDOM.count(document, ~s([data-element="navbar"] [data-part="list"])) == 1
    assert TestDOM.count(document, ~s([data-element="navbar_item"])) == 2
  end

  test "the label names the navigation landmark" do
    document = render(&TestComponent.labelled/1)

    assert TestDOM.attr(document, ~s([data-element="navbar"]), "aria-label") == "Site"
  end

  test "maps loop, disabled, scrollable, and fadable flags and makes a disabled navbar inert" do
    document = render(&TestComponent.overflow/1)
    root = ~s([data-element="navbar"])

    assert TestDOM.attr(document, root, "data-loop") == "false"
    assert TestDOM.attr(document, root, "data-disabled") == ""
    assert TestDOM.attr(document, root, "data-scrollable") == ""
    assert TestDOM.attr(document, root, "data-fadable") == ""
    assert TestDOM.attr(document, root, "inert") == ""
  end
end
