defmodule FlintUI.Base.BreadcrumbsItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def link(assigns) do
      ~H"""
      <.breadcrumbs_item navigate="/">Home</.breadcrumbs_item>
      """
    end

    def current(assigns) do
      ~H"""
      <.breadcrumbs_item current>Post</.breadcrumbs_item>
      """
    end

    def current_link(assigns) do
      ~H"""
      <.breadcrumbs_item href="/post" current>Post</.breadcrumbs_item>
      """
    end

    def plain(assigns) do
      ~H"""
      <.breadcrumbs_item>Section</.breadcrumbs_item>
      """
    end

    def patch_link(assigns) do
      ~H"""
      <.breadcrumbs_item patch="/post">Post</.breadcrumbs_item>
      """
    end

    def href_link(assigns) do
      ~H"""
      <.breadcrumbs_item href="/post">Post</.breadcrumbs_item>
      """
    end

    def link_with_target(assigns) do
      ~H"""
      <.breadcrumbs_item navigate="/post" target="_blank">Post</.breadcrumbs_item>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a list item with a separator and link content" do
    document = render(&TestComponent.link/1)
    root = ~s([data-element="breadcrumbs_item"])

    assert TestDOM.attr(document, root, "data-part") == "item"
    assert TestDOM.count(document, ~s(#{root} > [data-part="separator"])) == 1
    assert TestDOM.attr(document, ~s([data-part="separator"]), "aria-hidden") == "true"
    assert TestDOM.count(document, ~s(a[data-part="content"])) == 1
    assert TestDOM.attr(document, ~s([data-part="content"]), "href") == "/"
  end

  test "current marks the item and sets aria-current on the content" do
    document = render(&TestComponent.current/1)
    root = ~s([data-element="breadcrumbs_item"])

    assert TestDOM.attr(document, root, "data-current") == ""
    assert TestDOM.attr(document, ~s([data-part="content"]), "aria-current") == "page"
    assert TestDOM.text(document, ~s([data-part="content"])) == "Post"
  end

  test "a current link keeps link semantics and adds aria-current" do
    document = render(&TestComponent.current_link/1)
    content = ~s([data-part="content"])

    assert TestDOM.count(document, ~s(a[data-part="content"])) == 1
    assert TestDOM.attr(document, content, "href") == "/post"
    assert TestDOM.attr(document, content, "aria-current") == "page"
  end

  test "a non-current item has no data-current or aria-current" do
    document = render(&TestComponent.plain/1)
    root = ~s([data-element="breadcrumbs_item"])

    assert TestDOM.empty?(document, ~s(#{root}[data-current]))
    assert TestDOM.empty?(document, ~s([data-part="content"][aria-current]))
  end

  test "every rendered part attribute is declared in the schema" do
    # href and the data-phx-link hooks mirror the destination props passed
    # through :rest to the Phoenix link component.
    link_ignores = ["href", "data-phx-link", "data-phx-link-state"]

    scenarios = [
      {&TestComponent.link/1, link_ignores},
      {&TestComponent.current/1, []},
      {&TestComponent.current_link/1, ["href"]},
      {&TestComponent.plain/1, []},
      {&TestComponent.patch_link/1, link_ignores},
      {&TestComponent.href_link/1, ["href"]},
      {&TestComponent.link_with_target/1, link_ignores ++ ["target"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)

      PartsContract.assert_emitted_declared(FlintUI.Base.BreadcrumbsItem, document,
        ignore: ignore
      )
    end
  end

  test "declared state selectors match the rendered DOM" do
    item = FlintUI.Base.BreadcrumbsItem

    link = render(&TestComponent.link/1)
    PartsContract.assert_state(item, link, "current", false)

    plain = render(&TestComponent.plain/1)
    PartsContract.assert_state(item, plain, "current", false)

    current = render(&TestComponent.current/1)
    PartsContract.assert_state(item, current, "current")

    current_link = render(&TestComponent.current_link/1)
    PartsContract.assert_state(item, current_link, "current")
  end
end
