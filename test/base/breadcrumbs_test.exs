defmodule FlintUI.Base.BreadcrumbsTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.breadcrumbs>
        <.breadcrumbs_item navigate="/">Home</.breadcrumbs_item>
        <.breadcrumbs_item navigate="/blog">Blog</.breadcrumbs_item>
        <.breadcrumbs_item current>Post</.breadcrumbs_item>
      </.breadcrumbs>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.breadcrumbs label="You are here">
        <.breadcrumbs_item navigate="/">Home</.breadcrumbs_item>
      </.breadcrumbs>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a nav landmark with the default label around an ordered list" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="breadcrumbs"])

    assert TestDOM.count(document, ~s(nav[data-element="breadcrumbs"])) == 1
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "aria-label") == "Breadcrumb"
    assert TestDOM.count(document, ~s(ol[data-part="list"])) == 1
    assert TestDOM.count(document, ~s([data-element="breadcrumbs_item"])) == 3
  end

  test "the label prop names the navigation landmark" do
    document = render(&TestComponent.labelled/1)

    assert TestDOM.attr(document, ~s([data-element="breadcrumbs"]), "aria-label") ==
             "You are here"
  end
end
