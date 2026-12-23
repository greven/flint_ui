defmodule FlintUI.Base.IconTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.icon name="lucide-house" />
      """
    end

    def with_class(assigns) do
      ~H"""
      <.icon name="lucide-house" class="size-5 text-red-500" />
      """
    end

    def with_label(assigns) do
      ~H"""
      <.icon name="lucide-circle-alert" label="Error" />
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.icon name="lucide-house" phx-click="clicked" data-role="test" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a span with the icon name as a class" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="icon"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert "lucide-house" in TestDOM.classes(document, root)
  end

  test "is decorative by default" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="icon"])

    assert TestDOM.attr(document, root, "aria-hidden") == "true"
    assert TestDOM.attr(document, root, "role") == nil
    assert TestDOM.attr(document, root, "aria-label") == nil
  end

  test "merges additional classes for sizing and color" do
    document = render(&TestComponent.with_class/1)
    classes = TestDOM.classes(document, ~s([data-element="icon"]))

    assert "lucide-house" in classes
    assert "size-5" in classes
    assert "text-red-500" in classes
  end

  test "a label exposes the icon as an image" do
    document = render(&TestComponent.with_label/1)
    root = ~s([data-element="icon"])

    assert TestDOM.attr(document, root, "role") == "img"
    assert TestDOM.attr(document, root, "aria-label") == "Error"
    assert TestDOM.attr(document, root, "aria-hidden") == nil
  end

  test "passes through global attributes" do
    document = render(&TestComponent.with_rest/1)
    root = ~s([data-element="icon"])

    assert TestDOM.attr(document, root, "phx-click") == "clicked"
    assert TestDOM.attr(document, root, "data-role") == "test"
  end

  test "every rendered part attribute is declared in the schema" do
    # `class` merges the public `name` and `class` props; the rest are caller globals.
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.with_class/1, ["class"]},
      {&TestComponent.with_label/1, ["class"]},
      {&TestComponent.with_rest/1, ["class", "phx-click", "data-role"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Icon, document, ignore: ignore)
    end
  end
end
