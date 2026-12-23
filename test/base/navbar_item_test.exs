defmodule FlintUI.Base.NavbarItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def link(assigns) do
      ~H"""
      <.navbar_item navigate="/projects">Projects</.navbar_item>
      """
    end

    def plain(assigns) do
      ~H"""
      <.navbar_item>Soon</.navbar_item>
      """
    end

    def active(assigns) do
      ~H"""
      <.navbar_item navigate="/projects" active>Projects</.navbar_item>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.navbar_item navigate="/projects" disabled>Projects</.navbar_item>
      """
    end

    def href_link(assigns) do
      ~H"""
      <.navbar_item href="/projects">Projects</.navbar_item>
      """
    end

    def patch_link(assigns) do
      ~H"""
      <.navbar_item patch="/projects">Projects</.navbar_item>
      """
    end

    def link_with_target(assigns) do
      ~H"""
      <.navbar_item navigate="/projects" target="_blank">Projects</.navbar_item>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "a destination renders a link inside a list item" do
    document = render(&TestComponent.link/1)
    root = ~s([data-element="navbar_item"])

    assert TestDOM.attr(document, root, "data-part") == "item"
    content = ~s([data-element="navbar_item"] [data-part="content"])
    assert TestDOM.attr(document, content, "href") == "/projects"
    assert TestDOM.text(document, content) == "Projects"
  end

  test "plain text renders a non-link container" do
    document = render(&TestComponent.plain/1)
    content = ~s([data-element="navbar_item"] [data-part="content"])

    assert TestDOM.attr(document, content, "href") == nil
    assert TestDOM.text(document, content) == "Soon"
  end

  test "the active item marks its content with aria-current" do
    document = render(&TestComponent.active/1)
    root = ~s([data-element="navbar_item"])
    content = ~s([data-element="navbar_item"] [data-part="content"])

    assert TestDOM.attr(document, root, "data-active") == ""
    assert TestDOM.attr(document, content, "aria-current") == "page"
  end

  test "a disabled item renders non-focusable text and drops its destination" do
    document = render(&TestComponent.disabled/1)
    root = ~s([data-element="navbar_item"])
    content = ~s([data-element="navbar_item"] [data-part="content"])

    assert TestDOM.attr(document, root, "data-disabled") == ""
    assert TestDOM.attr(document, content, "href") == nil
    assert TestDOM.attr(document, content, "aria-disabled") == "true"
  end

  test "every rendered part attribute is declared in the schema" do
    # href and the data-phx-link hooks mirror the destination props passed
    # through :rest to the Phoenix link component.
    link_ignores = ["href", "data-phx-link", "data-phx-link-state"]

    scenarios = [
      {&TestComponent.link/1, link_ignores},
      {&TestComponent.plain/1, []},
      {&TestComponent.active/1, link_ignores},
      {&TestComponent.disabled/1, []},
      {&TestComponent.href_link/1, ["href"]},
      {&TestComponent.patch_link/1, link_ignores},
      {&TestComponent.link_with_target/1, link_ignores ++ ["target"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.NavbarItem, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    item = FlintUI.Base.NavbarItem

    link = render(&TestComponent.link/1)
    PartsContract.assert_state(item, link, "active", false)
    PartsContract.assert_state(item, link, "disabled", false)

    plain = render(&TestComponent.plain/1)
    PartsContract.assert_state(item, plain, "active", false)
    PartsContract.assert_state(item, plain, "disabled", false)

    active = render(&TestComponent.active/1)
    PartsContract.assert_state(item, active, "active")
    PartsContract.assert_state(item, active, "disabled", false)

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(item, disabled, "disabled")
    PartsContract.assert_state(item, disabled, "active", false)
  end
end
