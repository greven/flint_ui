defmodule FlintUI.Base.RelativeTimeTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def paragraph(assigns) do
      ~H"""
      <.relative_time
        at={~U[2004-09-22 08:00:00Z]}
        now={~U[2004-10-08 08:00:00Z]}
      />.
      """
    end
  end

  test "does not add whitespace around the phrase when followed by punctuation" do
    html = render_component(&TestComponent.paragraph/1, %{})
    document = LazyHTML.from_fragment(html)

    time = LazyHTML.query(document, ~s([data-element="relative_time"]))
    assert LazyHTML.text(time) == "2 weeks ago"

    assert LazyHTML.text(document) |> String.trim() == "2 weeks ago."
  end
end
