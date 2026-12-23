defmodule FlintUI.Base.HeadingTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.heading>Release notes</.heading>
      """
    end

    def with_slots(assigns) do
      ~H"""
      <.heading as="h1" id="release-title">
        <:kicker>Changelog</:kicker>
        Release notes
        <:subtitle>Everything new in this version.</:subtitle>
      </.heading>
      """
    end

    def with_level(assigns) do
      ~H"""
      <.heading as="h3">Section title</.heading>
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.heading as="h2" class="title-x" aria-describedby="note">Title</.heading>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="heading"])

  test "renders an h2 inside a root wrapper by default" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @selector) == 1
    assert TestDOM.attr(document, @selector, "data-part") == "root"

    heading = ~s([data-part="heading"])
    assert TestDOM.count(document, heading) == 1
    assert TestDOM.attr(document, heading, "data-level") == "h2"
    assert TestDOM.text(document, heading) == "Release notes"

    root = TestDOM.query(document, heading)
    assert LazyHTML.tag(root) == ["h2"]
  end

  test "renders the kicker before and subtitle after the heading" do
    document = render(&TestComponent.with_slots/1)

    assert TestDOM.text(document, ~s([data-part="kicker"])) == "Changelog"
    assert TestDOM.text(document, ~s([data-part="heading"])) == "Release notes"
    assert TestDOM.text(document, ~s([data-part="subtitle"])) == "Everything new in this version."

    heading = TestDOM.query(document, ~s([data-part="heading"]))
    assert LazyHTML.tag(heading) == ["h1"]
    assert TestDOM.attr(document, ~s([data-part="heading"]), "id") == "release-title"
  end

  test "keeps the kicker and subtitle outside the heading element" do
    document = render(&TestComponent.with_slots/1)

    heading_html = document |> TestDOM.query(~s([data-part="heading"])) |> LazyHTML.to_html()
    refute heading_html =~ "Changelog"
    refute heading_html =~ "Everything new"
  end

  test "renders the requested heading level through as" do
    document = render(&TestComponent.with_level/1)

    heading = TestDOM.query(document, ~s([data-part="heading"]))
    assert LazyHTML.tag(heading) == ["h3"]
    assert TestDOM.attr(document, ~s([data-part="heading"]), "data-level") == "h3"
  end

  test "every rendered part attribute is declared in the schema" do
    # Caller globals land on the native heading element.
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.with_slots/1, []},
      {&TestComponent.with_level/1, []},
      {&TestComponent.with_rest/1, ["class", "aria-describedby"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Heading, document, ignore: ignore)
    end
  end
end
