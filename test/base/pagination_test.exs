defmodule FlintUI.Base.PaginationTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def navigate(assigns) do
      ~H"""
      <.pagination page={5} page_count={10} page_path={fn page -> "/posts?page=#{page}" end} />
      """
    end

    def event(assigns) do
      ~H"""
      <.pagination id="pg" page={2} page_count={10} on_change="page_changed" />
      """
    end

    def first(assigns) do
      ~H"""
      <.pagination page={1} page_count={10} page_path={fn page -> "/posts?page=#{page}" end} />
      """
    end

    def small(assigns) do
      ~H"""
      <.pagination page={2} page_count={4} page_path={fn page -> "/posts?page=#{page}" end} />
      """
    end

    def none(assigns) do
      ~H"""
      <.pagination page={1} page_count={0} page_path={fn page -> "/posts?page=#{page}" end} />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  defp page_numbers(document) do
    document
    |> TestDOM.query(~s([data-part="page"]))
    |> Enum.map(&(LazyHTML.text(&1) |> String.trim()))
  end

  test "renders a labelled navigation landmark around a list of controls" do
    document = render(&TestComponent.navigate/1)
    root = ~s([data-element="pagination"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "aria-label") == "Pagination"
    assert TestDOM.count(document, ~s([data-part="list"])) == 1
    assert TestDOM.count(document, ~s([data-part="page"])) == 5
    assert TestDOM.count(document, ~s([data-part="ellipsis"])) == 2
  end

  test "shows the first, last, and current window with ellipses" do
    document = render(&TestComponent.navigate/1)

    assert page_numbers(document) == ["1", "4", "5", "6", "10"]
  end

  test "marks the current page with aria-current and data-state" do
    document = render(&TestComponent.navigate/1)

    current =
      TestDOM.query(document, ~s([data-part="page"]))
      |> Enum.find(&(LazyHTML.text(&1) |> String.trim() == "5"))

    assert LazyHTML.attribute(current, "aria-current") == ["page"]
    assert LazyHTML.attribute(current, "data-state") == ["on"]
    assert LazyHTML.attribute(current, "aria-label") == ["Page 5"]
  end

  test "link mode renders navigate links with destinations" do
    document = render(&TestComponent.navigate/1)

    page4 =
      TestDOM.query(document, ~s([data-part="page"]))
      |> Enum.find(&(LazyHTML.text(&1) |> String.trim() == "4"))

    assert LazyHTML.attribute(page4, "href") == ["/posts?page=4"]
    assert LazyHTML.attribute(page4, "data-phx-link") == ["redirect"]
  end

  test "disables prev on the first page" do
    document = render(&TestComponent.first/1)
    prev = ~s([data-part="prev"])

    assert TestDOM.attr(document, prev, "data-disabled") == ""
    assert TestDOM.attr(document, prev, "aria-disabled") == "true"
    assert TestDOM.attr(document, prev, "href") == nil
    assert TestDOM.attr(document, ~s([data-part="next"]), "data-disabled") == nil
  end

  test "event mode pushes on_change from enabled controls" do
    document = render(&TestComponent.event/1)

    page4 =
      TestDOM.query(document, ~s([data-part="page"]))
      |> Enum.find(&(LazyHTML.text(&1) |> String.trim() == "4"))

    assert LazyHTML.attribute(page4, "phx-click") == ["page_changed"]
    assert LazyHTML.attribute(page4, "phx-value-page") == ["4"]

    current =
      TestDOM.query(document, ~s([data-part="page"]))
      |> Enum.find(&(LazyHTML.text(&1) |> String.trim() == "2"))

    assert LazyHTML.attribute(current, "phx-click") == []
    assert LazyHTML.attribute(current, "aria-current") == ["page"]
  end

  test "renders every page when the range fits without an ellipsis" do
    document = render(&TestComponent.small/1)

    assert page_numbers(document) == ["1", "2", "3", "4"]
    assert TestDOM.empty?(document, ~s([data-part="ellipsis"]))
  end

  test "renders nothing when there are no pages" do
    document = render(&TestComponent.none/1)

    assert TestDOM.empty?(document, ~s([data-element="pagination"]))
  end
end
