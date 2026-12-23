defmodule FlintUI.Base.EmptyTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def defaults(assigns) do
      ~H"""
      <.empty title="No projects" description="Create one to get started." />
      """
    end

    def with_icon(assigns) do
      ~H"""
      <.empty icon="lucide-folder-plus" title="No projects" />
      """
    end

    def custom_media(assigns) do
      ~H"""
      <.empty icon="lucide-folder-plus" title="No team">
        <:media><span data-test="custom-media">Team illustration</span></:media>
      </.empty>
      """
    end

    def with_slots(assigns) do
      ~H"""
      <.empty title="No projects">
        Try a different search.
        <:actions><button type="button">Create</button></:actions>
        <:footer><a href="/guides">Learn More</a></:footer>
      </.empty>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.empty
        as="section"
        title="No data"
        title_as="h3"
        title_id="empty-title"
        description="Nothing here yet."
        description_id="empty-description"
      />
      """
    end

    def bare(assigns) do
      ~H"""
      <.empty />
      """
    end

    def aria_label(assigns) do
      ~H"""
      <.empty title="No data" title_id="empty-title" aria-label="Nothing here" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="empty"])

  test "renders the root with title and description parts" do
    document = render(&TestComponent.defaults/1)

    assert TestDOM.count(document, @selector) == 1
    assert TestDOM.attr(document, @selector, "data-part") == "root"

    assert TestDOM.count(document, ~s([data-part="header"])) == 1
    assert TestDOM.text(document, ~s([data-part="title"])) == "No projects"
    assert TestDOM.text(document, ~s([data-part="description"])) == "Create one to get started."
  end

  test "renders the title as an h2 by default" do
    document = render(&TestComponent.defaults/1)

    title = TestDOM.query(document, ~s([data-part="title"]))
    assert LazyHTML.tag(title) == ["h2"]
  end

  test "renders the generated icon in a decorative media part" do
    document = render(&TestComponent.with_icon/1)

    media = ~s([data-part="media"])
    assert TestDOM.attr(document, media, "data-media") == "icon"
    assert TestDOM.attr(document, media, "aria-hidden") == "true"
    assert TestDOM.count(document, ~s(#{media} [data-element="icon"])) == 1
  end

  test "a custom media slot wins over the icon" do
    document = render(&TestComponent.custom_media/1)

    media = ~s([data-part="media"])
    assert TestDOM.attr(document, media, "data-media") == "custom"
    assert TestDOM.attr(document, media, "aria-hidden") == nil
    assert TestDOM.count(document, ~s(#{media} [data-test="custom-media"])) == 1
    assert TestDOM.empty?(document, ~s(#{media} [data-element="icon"]))
  end

  test "renders body, actions, and footer slots" do
    document = render(&TestComponent.with_slots/1)

    assert TestDOM.text(document, ~s([data-part="body"])) =~ "Try a different search."
    assert TestDOM.count(document, ~s([data-part="actions"] button)) == 1
    assert TestDOM.text(document, ~s([data-part="footer"])) =~ "Learn More"
  end

  test "wires aria-labelledby and aria-describedby from title_id and description_id" do
    document = render(&TestComponent.labelled/1)

    assert TestDOM.attr(document, @selector, "aria-labelledby") == "empty-title"
    assert TestDOM.attr(document, @selector, "aria-describedby") == "empty-description"

    title = TestDOM.query(document, ~s([data-part="title"]))
    assert LazyHTML.tag(title) == ["h3"]
    assert TestDOM.attr(document, ~s([data-part="title"]), "id") == "empty-title"
    assert TestDOM.attr(document, ~s([data-part="description"]), "id") == "empty-description"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.defaults/1, []},
      {&TestComponent.with_icon/1, []},
      {&TestComponent.custom_media/1, []},
      {&TestComponent.with_slots/1, []},
      {&TestComponent.labelled/1, []},
      {&TestComponent.bare/1, []},
      {&TestComponent.aria_label/1, ["aria-label"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Empty, document, ignore: ignore)
    end
  end
end
