defmodule FlintUI.Base.FlagTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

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
end
