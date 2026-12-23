defmodule FlintUI.Base.PaginationTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def last(assigns) do
      ~H"""
      <.pagination page={10} page_count={10} page_path={fn page -> "/posts?page=#{page}" end} />
      """
    end

    def patch(assigns) do
      ~H"""
      <.pagination
        page={5}
        page_count={10}
        page_path={fn page -> "/posts?page=#{page}" end}
        navigation="patch"
      />
      """
    end

    def href(assigns) do
      ~H"""
      <.pagination
        page={5}
        page_count={10}
        page_path={fn page -> "/posts?page=#{page}" end}
        navigation="href"
      />
      """
    end

    def event_first(assigns) do
      ~H"""
      <.pagination id="pg-first" page={1} page_count={10} on_change="page_changed" />
      """
    end

    def event_derived_id(assigns) do
      ~H"""
      <.pagination page={2} page_count={4} on_change="page_changed" />
      """
    end

    def classed(assigns) do
      ~H"""
      <.pagination
        page={2}
        page_count={4}
        page_path={fn page -> "/posts?page=#{page}" end}
        class="extra"
        data-test="pg"
      />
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

  test "every rendered part attribute is declared in the schema" do
    # href and the data-phx-link hooks mirror the destination props applied
    # through the Phoenix link component; type is native on the event buttons;
    # class mirrors the :class prop (rendered on the root in every scenario).
    link_ignores = ["href", "data-phx-link", "data-phx-link-state", "class"]

    scenarios = [
      {&TestComponent.navigate/1, link_ignores},
      {&TestComponent.event/1, ["type", "class"]},
      {&TestComponent.first/1, link_ignores},
      {&TestComponent.small/1, link_ignores},
      {&TestComponent.last/1, link_ignores},
      {&TestComponent.patch/1, link_ignores},
      {&TestComponent.href/1, ["href", "class"]},
      {&TestComponent.event_first/1, ["type", "class"]},
      {&TestComponent.event_derived_id/1, ["type", "class"]},
      {&TestComponent.classed/1, link_ignores ++ ["data-test"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Pagination, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    pagination = FlintUI.Base.Pagination

    navigate = render(&TestComponent.navigate/1)
    PartsContract.assert_state(pagination, navigate, "current")
    PartsContract.assert_state(pagination, navigate, "disabled", false)

    first = render(&TestComponent.first/1)
    PartsContract.assert_state(pagination, first, "disabled")
    PartsContract.assert_state(pagination, first, "current")

    last = render(&TestComponent.last/1)
    PartsContract.assert_state(pagination, last, "disabled")

    event_first = render(&TestComponent.event_first/1)
    PartsContract.assert_state(pagination, event_first, "disabled")
    PartsContract.assert_state(pagination, event_first, "current")

    small = render(&TestComponent.small/1)
    PartsContract.assert_state(pagination, small, "current")
    PartsContract.assert_state(pagination, small, "disabled", false)

    # page_count 0 renders no root, so no state can match.
    none = render(&TestComponent.none/1)
    PartsContract.assert_state(pagination, none, "current", false)
    PartsContract.assert_state(pagination, none, "disabled", false)
  end
end
