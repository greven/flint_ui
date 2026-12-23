defmodule FlintUI.Base.SkeletonTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def styled(assigns) do
      ~H"""
      <.skeleton style="block-size: 0.75rem" />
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

  test "every rendered part attribute is declared in the schema" do
    # `class` and `style` mirror public props; HEEx renders class even when empty.
    scenarios = [
      {&TestComponent.defaults/1, ["id", "data-role", "class"]},
      {&TestComponent.inline/1, ["class"]},
      {&TestComponent.styled/1, ["class", "style"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Skeleton, document, ignore: ignore)
    end
  end
end
