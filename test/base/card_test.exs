defmodule FlintUI.Base.CardTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.PartsContract

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.card>
        <:title>Savings</:title>
        <:description>Updated just now</:description>
      </.card>
      """
    end

    def title_after_description(assigns) do
      ~H"""
      <.card title_position="end">
        <:title>Savings</:title>
        <:description>Updated just now</:description>
      </.card>
      """
    end

    def section_overrides(assigns) do
      ~H"""
      <.card>
        <:section padded={false} divided={false}>Media</:section>
        <:section padded={true} divided={true}>Detail</:section>
        <:section>Default</:section>
      </.card>
      """
    end

    def full(assigns) do
      ~H"""
      <.card title_id="card-title" description_id="card-desc" title_as="h2">
        <:corner><span data-test="corner">↗</span></:corner>
        <:title>Savings</:title>
        <:description>Updated just now</:description>
        <:header_actions><button type="button">Edit</button></:header_actions>
        <:header><span data-test="header-content">Extra</span></:header>
        <p data-test="body">Body</p>
        <:section>More</:section>
        <:footer><span data-test="footer-content">3 repositories</span></:footer>
        <:footer_actions><button type="button">View</button></:footer_actions>
      </.card>
      """
    end

    def linked(assigns) do
      ~H"""
      <.card href="/repositories/flint_ui" title_id="repo-title">
        <:title>flint_ui</:title>
        <p>Open the repository</p>
      </.card>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  defp header_part_order(document) do
    document
    |> LazyHTML.query(~s([data-part="header"] > [data-part]))
    |> Enum.flat_map(&LazyHTML.attribute(&1, "data-part"))
  end

  defp attr(document, name) do
    document
    |> LazyHTML.query(~s([data-element="card"]))
    |> LazyHTML.attribute(name)
  end

  defp section_attrs(document) do
    document
    |> LazyHTML.query(~s([data-part="section"]))
    |> Enum.map(fn section ->
      {LazyHTML.attribute(section, "data-padded"), LazyHTML.attribute(section, "data-divided")}
    end)
  end

  test "renders the title before the description by default" do
    document = render(&TestComponent.default/1)

    assert header_part_order(document) == ["title", "description"]
    assert attr(document, "data-title-position") == ["start"]
  end

  test "renders the title after the description with title_position=\"end\"" do
    document = render(&TestComponent.title_after_description/1)

    assert header_part_order(document) == ["description", "title"]
    assert attr(document, "data-title-position") == ["end"]
  end

  test "forwards padded and divided overrides on each section" do
    document = render(&TestComponent.section_overrides/1)

    assert section_attrs(document) == [
             {[], ["false"]},
             {[""], ["true"]},
             {[""], []}
           ]
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.title_after_description/1, []},
      {&TestComponent.section_overrides/1, []},
      {&TestComponent.full/1, []},
      {&TestComponent.linked/1, ["href"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Card, document, ignore: ignore)
    end
  end
end
