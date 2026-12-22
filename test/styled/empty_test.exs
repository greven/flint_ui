defmodule FlintUI.Styled.EmptyTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:empty, ~S'''
      def defaults(assigns) do
        ~H"""
        <.empty title="No projects" description="Create one to get started." />
        """
      end

      def outline(assigns) do
        ~H"""
        <.empty variant="outline" title="No results" />
        """
      end

      def soft(assigns) do
        ~H"""
        <.empty variant="soft" size="sm" title="No results" />
        """
      end

      def composed(assigns) do
        ~H"""
        <.empty
          icon="lucide-folder-plus"
          title="No projects"
          description="Create one to get started."
          class="fl-max-w-lg"
          id="empty-state"
        >
          <:actions>
            <button type="button">Create Project</button>
            <button type="button">Import Project</button>
          </:actions>
          <:footer><a href="/guides/projects">Learn More</a></:footer>
        </.empty>
        """
      end

      def heading(assigns) do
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
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default treatment onto the data hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :empty)) == ["div"]
    assert attr(document, :empty, "data-empty") == [""]
    assert attr(document, :empty, "data-variant") == ["ghost"]
    assert attr(document, :empty, "data-size") == ["md"]
  end

  test "maps outline and soft variants onto the root", %{wrapper: wrapper} do
    assert render(wrapper, :outline) |> attr(:empty, "data-variant") == ["outline"]

    soft = render(wrapper, :soft)
    assert attr(soft, :empty, "data-variant") == ["soft"]
    assert attr(soft, :empty, "data-size") == ["sm"]
  end

  test "forwards the icon, slots, class, and rest", %{wrapper: wrapper} do
    document = render(wrapper, :composed)

    assert attr(document, :empty, "id") == ["empty-state"]
    assert attr(document, :empty, "class") == ["fl-max-w-lg"]

    media = part(document, "media")
    assert part_attr(document, "media", "data-media") == ["icon"]

    assert LazyHTML.query(media, ~s([data-element="icon"])) |> LazyHTML.attribute("class") == [
             "lucide-folder-plus"
           ]

    assert LazyHTML.query(part(document, "actions"), "button") |> Enum.count() == 2
    assert LazyHTML.text(part(document, "footer")) == "Learn More"
  end

  test "forwards the root element, heading, and ids", %{wrapper: wrapper} do
    document = render(wrapper, :heading)

    assert LazyHTML.tag(root(document, :empty)) == ["section"]
    assert attr(document, :empty, "aria-labelledby") == ["empty-title"]
    assert attr(document, :empty, "aria-describedby") == ["empty-description"]
    assert LazyHTML.tag(part(document, "title")) == ["h3"]
  end
end
