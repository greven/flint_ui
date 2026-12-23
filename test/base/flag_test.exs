defmodule FlintUI.Base.FlagTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.flag code="pt" />
      """
    end

    def with_shape(assigns) do
      ~H"""
      <.flag code="pt" shape="square" />
      """
    end

    def with_label(assigns) do
      ~H"""
      <.flag code="pt" label="Portugal" />
      """
    end

    def with_path(assigns) do
      ~H"""
      <.flag code="pt" path="/assets/flags/" />
      """
    end

    def with_class(assigns) do
      ~H"""
      <.flag code="pt" class="inline-block" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="flag"])

  test "renders a decorative flag with the resolved name and shape" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @selector) == 1
    assert TestDOM.attr(document, @selector, "data-part") == "root"
    assert TestDOM.attr(document, @selector, "data-name") == "flag-pt"
    assert TestDOM.attr(document, @selector, "data-shape") == "regular"
    assert TestDOM.attr(document, @selector, "aria-hidden") == "true"
    assert TestDOM.attr(document, @selector, "role") == nil

    styles = TestDOM.style_vars(document, @selector)
    assert styles["background-image"] == ~s|url("/images/flags/pt.svg")|
  end

  test "maps square shape to the 1:1 asset" do
    document = render(&TestComponent.with_shape/1)

    assert TestDOM.attr(document, @selector, "data-name") == "flag-pt-square"
    assert TestDOM.attr(document, @selector, "data-shape") == "square"

    styles = TestDOM.style_vars(document, @selector)
    assert styles["background-image"] == ~s|url("/images/flags/pt-square.svg")|
  end

  test "a label exposes the flag as an image" do
    document = render(&TestComponent.with_label/1)

    assert TestDOM.attr(document, @selector, "role") == "img"
    assert TestDOM.attr(document, @selector, "aria-label") == "Portugal"
    assert TestDOM.attr(document, @selector, "aria-hidden") == nil
  end

  test "path overrides the default asset base" do
    document = render(&TestComponent.with_path/1)

    styles = TestDOM.style_vars(document, @selector)
    assert styles["background-image"] == ~s|url("/assets/flags/pt.svg")|
  end

  test "every rendered part attribute is declared in the schema" do
    # class is a styling pass-through; the inline attribute renders even when
    # empty, so every scenario ignores it
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.with_shape/1, ["class"]},
      {&TestComponent.with_label/1, ["class"]},
      {&TestComponent.with_path/1, ["class"]},
      {&TestComponent.with_class/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Flag, document, ignore: ignore)
    end
  end
end
