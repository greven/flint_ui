defmodule FlintUI.Styled.ProseTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:prose, ~S'''
      def defaults(assigns) do
        ~H"""
        <.prose>
          <h2>Installation</h2>
          <p>Add the dependency.</p>
        </.prose>
        """
      end

      def customized(assigns) do
        ~H"""
        <.prose
          as="article"
          size="lg"
          spacing="sm"
          id="guide"
          class="custom"
          aria-labelledby="title"
        >
          <h2 id="title">Installation</h2>
          <p>Content</p>
          <div data-prose-ignore>
            <button type="button">Demo</button>
          </div>
        </.prose>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the prose and typography hooks with defaults", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :prose)) == ["div"]
    assert attr(document, :prose, "data-part") == ["root"]
    assert attr(document, :prose, "data-prose") == [""]
    assert attr(document, :prose, "data-typography") == [""]
    assert attr(document, :prose, "data-size") == ["md"]
    assert attr(document, :prose, "data-spacing") == ["md"]
    assert LazyHTML.query(document, ~s([data-element="prose"] h2)) |> Enum.count() == 1
  end

  test "maps size and spacing and forwards the element and global attributes", %{wrapper: wrapper} do
    document = render(wrapper, :customized)

    assert LazyHTML.tag(root(document, :prose)) == ["article"]
    assert attr(document, :prose, "data-size") == ["lg"]
    assert attr(document, :prose, "data-spacing") == ["sm"]
    assert attr(document, :prose, "id") == ["guide"]
    assert attr(document, :prose, "class") == ["custom"]
    assert attr(document, :prose, "aria-labelledby") == ["title"]
  end

  test "preserves semantic content and the raw subtree opt-out", %{wrapper: wrapper} do
    document = render(wrapper, :customized)

    assert LazyHTML.query(document, ~s([data-element="prose"] h2#title)) |> Enum.count() == 1

    assert LazyHTML.query(document, ~s([data-prose-ignore] button[type="button"]))
           |> Enum.count() == 1
  end
end
