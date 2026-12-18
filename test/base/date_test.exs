defmodule FlintUI.Base.DateTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def paragraph(assigns) do
      ~H"""
      <.date value={~D[2004-09-22]} />.
      """
    end
  end

  test "does not add whitespace around the text when followed by punctuation" do
    html = render_component(&TestComponent.paragraph/1, %{})
    document = LazyHTML.from_fragment(html)

    time = LazyHTML.query(document, ~s([data-element="date"]))
    assert LazyHTML.text(time) == "Sep 22, 2004"

    assert LazyHTML.text(document) |> String.trim() == "Sep 22, 2004."
  end
end
