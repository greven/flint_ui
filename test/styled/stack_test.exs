defmodule FlintUI.Styled.StackTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:stack, ~S'''
      def defaults(assigns) do
        ~H"""
        <.stack>
          <p>First</p>
          <p>Second</p>
        </.stack>
        """
      end

      def custom(assigns) do
        ~H"""
        <.stack
          align="center"
          gap="lg"
          justify="between"
          class="custom"
        >
          <p>First</p>
        </.stack>
        """
      end

      def semantic(assigns) do
        ~H"""
        <.stack as="section" aria-labelledby="stack-title">
          <h2 id="stack-title">Intro</h2>
        </.stack>
        """
      end

      def piled(assigns) do
        ~H"""
        <.stack pile limit="2" direction="down" shrink="lg" depth="strong" gap="sm">
          <p>First</p>
          <p>Second</p>
          <p>Third</p>
        </.stack>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the default layout hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :stack)) == ["div"]
    assert attr(document, :stack, "data-stack") == [""]
    assert attr(document, :stack, "data-align") == ["stretch"]
    assert attr(document, :stack, "data-gap") == ["md"]
    assert attr(document, :stack, "data-justify") == ["start"]
    assert attr(document, :stack, "data-pile") == []
  end

  test "maps align, gap, and justify onto their hooks", %{wrapper: wrapper} do
    document = render(wrapper, :custom)

    assert attr(document, :stack, "data-align") == ["center"]
    assert attr(document, :stack, "data-gap") == ["lg"]
    assert attr(document, :stack, "data-justify") == ["between"]
    assert attr(document, :stack, "class") == ["custom"]
  end

  test "renders the element chosen by as and forwards ARIA", %{wrapper: wrapper} do
    document = render(wrapper, :semantic)

    assert LazyHTML.tag(root(document, :stack)) == ["section"]
    assert attr(document, :stack, "data-stack") == [""]
    assert attr(document, :stack, "aria-labelledby") == ["stack-title"]
  end

  test "maps pile props onto their hooks", %{wrapper: wrapper} do
    document = render(wrapper, :piled)

    assert attr(document, :stack, "data-pile") == [""]
    assert attr(document, :stack, "data-limit") == ["2"]
    assert attr(document, :stack, "data-direction") == ["down"]
    assert attr(document, :stack, "data-shrink") == ["lg"]
    assert attr(document, :stack, "data-depth") == ["strong"]
    assert attr(document, :stack, "data-gap") == ["sm"]
  end

  test "renders the stacked children", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert root(document, :stack) |> LazyHTML.text() |> String.split() == ["First", "Second"]
  end
end
