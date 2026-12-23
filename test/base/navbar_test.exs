defmodule FlintUI.Base.NavbarTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def with_menu(assigns) do
      ~H"""
      <.navbar label="Primary">
        <.navbar_item navigate="/">Home</.navbar_item>
        <.navbar_menu label="Products">
          <.navbar_menu_item navigate="/products">Overview</.navbar_menu_item>
        </.navbar_menu>
      </.navbar>
      """
    end

    def classed(assigns) do
      ~H"""
      <.navbar class="extra">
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

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.labelled/1, []},
      {&TestComponent.overflow/1, []},
      {&TestComponent.with_menu/1, []},
      {&TestComponent.classed/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Navbar, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    navbar = FlintUI.Base.Navbar

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(navbar, default, "disabled", false)
    PartsContract.assert_state(navbar, default, "fade-start", false)
    PartsContract.assert_state(navbar, default, "fade-end", false)

    overflow = render(&TestComponent.overflow/1)
    PartsContract.assert_state(navbar, overflow, "disabled")

    # fade-start/fade-end are set by the hook while scrolling, not on the server.
    PartsContract.assert_state(navbar, overflow, "fade-start", false)
    PartsContract.assert_state(navbar, overflow, "fade-end", false)
  end
end
