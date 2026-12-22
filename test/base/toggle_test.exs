defmodule FlintUI.Base.ToggleTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.toggle>Bold</.toggle>
      """
    end

    def toggled(assigns) do
      ~H"""
      <.toggle toggled>Bold</.toggle>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.toggle disabled>Bold</.toggle>
      """
    end

    def loading(assigns) do
      ~H"""
      <.toggle loading>Bold</.toggle>
      """
    end

    def pending_submit(assigns) do
      ~H"""
      <.toggle loading type="submit">Save</.toggle>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="toggle"])

  test "renders a native button with a safe default type" do
    document = render(&TestComponent.default/1)

    root = TestDOM.query(document, @root)
    assert LazyHTML.tag(root) == ["button"]
    assert TestDOM.attr(document, @root, "type") == "button"
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.text(document, @root) == "Bold"
  end

  test "reflects the toggled state with aria-pressed and data-state" do
    document = render(&TestComponent.default/1)
    assert TestDOM.attr(document, @root, "aria-pressed") == "false"
    assert TestDOM.attr(document, @root, "data-state") == "off"

    document = render(&TestComponent.toggled/1)
    assert TestDOM.attr(document, @root, "aria-pressed") == "true"
    assert TestDOM.attr(document, @root, "data-state") == "on"
  end

  test "reflects the disabled state" do
    document = render(&TestComponent.disabled/1)

    assert TestDOM.attr(document, @root, "disabled") == ""
    assert TestDOM.attr(document, @root, "data-disabled") == ""
  end

  test "loading is pending, not disabled" do
    document = render(&TestComponent.loading/1)

    assert TestDOM.attr(document, @root, "data-loading") == ""
    assert TestDOM.attr(document, @root, "aria-busy") == "true"
    assert TestDOM.attr(document, @root, "aria-disabled") == "true"
    assert TestDOM.attr(document, @root, "disabled") == nil
    assert TestDOM.attr(document, @root, "data-disabled") == nil
  end

  test "a pending submit toggle does not submit the form" do
    document = render(&TestComponent.pending_submit/1)

    assert TestDOM.attr(document, @root, "type") == "button"
    assert TestDOM.attr(document, @root, "data-pending-submit") == ""
  end
end
