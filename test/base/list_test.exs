defmodule FlintUI.Base.ListTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.list id="post-details">
        <:item title="Title">The Pragmatic Programmer</:item>
        <:item title="Views">42</:item>
      </.list>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="list"])

  test "renders a semantic list of item rows" do
    document = render(&TestComponent.default/1)

    root = TestDOM.query(document, @selector)
    assert LazyHTML.tag(root) == ["ul"]
    assert TestDOM.attr(document, @selector, "data-part") == "root"
    assert TestDOM.attr(document, @selector, "id") == "post-details"

    rows = TestDOM.query(document, ~s(#{@selector} [data-element="item"]))
    assert Enum.count(rows) == 2
    assert Enum.all?(rows, &(LazyHTML.tag(&1) == ["li"]))

    assert TestDOM.text(document, @selector) =~ "Title"
    assert TestDOM.text(document, @selector) =~ "The Pragmatic Programmer"
    assert TestDOM.text(document, @selector) =~ "Views"
    assert TestDOM.text(document, @selector) =~ "42"
  end
end
