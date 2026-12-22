defmodule FlintUI.Base.SkeletonTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def defaults(assigns) do
      ~H"""
      <.skeleton id="loading" data-role="test" />
      """
    end

    def inline(assigns) do
      ~H"""
      <.skeleton as="span" class="fl-inline-block fl-w-40" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a decorative placeholder box on a div by default" do
    document = render(&TestComponent.defaults/1)

    root = ~s([data-element="skeleton"])
    assert TestDOM.count(document, root) == 1
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "aria-hidden") == "true"
    assert TestDOM.attr(document, root, "role") == nil
    assert TestDOM.attr(document, root, "tabindex") == nil
    assert TestDOM.text(document, root) == ""
  end

  test "forwards global attributes to the root" do
    document = render(&TestComponent.defaults/1)

    root = ~s([data-element="skeleton"])
    assert TestDOM.attr(document, root, "id") == "loading"
    assert TestDOM.attr(document, root, "data-role") == "test"
  end

  test "renders the inline element chosen by as" do
    document = render(&TestComponent.inline/1)

    root = TestDOM.query(document, ~s([data-element="skeleton"]))
    assert LazyHTML.tag(root) == ["span"]

    assert TestDOM.attr(document, ~s([data-element="skeleton"]), "class") ==
             "fl-inline-block fl-w-40"
  end
end
