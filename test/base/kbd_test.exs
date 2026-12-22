defmodule FlintUI.Base.KbdTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.kbd id="key" data-role="test">K</.kbd>
      """
    end

    def chord(assigns) do
      ~H"""
      <span><.kbd>⌘</.kbd>
      +
      <.kbd>K</.kbd></span>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="kbd"])

  test "renders the native kbd element with content" do
    document = render(&TestComponent.default/1)

    root = TestDOM.query(document, @selector)
    assert LazyHTML.tag(root) == ["kbd"]
    assert TestDOM.attr(document, @selector, "data-part") == "root"
    assert TestDOM.text(document, @selector) == "K"
  end

  test "forwards global attributes to the root" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, @selector, "id") == "key"
    assert TestDOM.attr(document, @selector, "data-role") == "test"
  end

  test "renders one element per key in a chord" do
    document = render(&TestComponent.chord/1)

    assert TestDOM.count(document, @selector) == 2

    text =
      document
      |> LazyHTML.text()
      |> String.replace(~r/\s+/, " ")
      |> String.trim()

    assert text == "⌘ + K"
  end
end
