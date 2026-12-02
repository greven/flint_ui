defmodule FlintUI.Styled.NumberTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:number, ~S'''
      def defaults(assigns) do
        ~H"""
        <.number value={1234.5} />
        """
      end

      def composing(assigns) do
        ~H"""
        <.number
          value={1234.5}
          size="3xl"
          color="success"
          animate="roll"
          id="total"
          class="custom"
          data-role="test"
        />
        """
      end

      def raw_color(assigns) do
        ~H"""
        <.number value={10} color="#1D72FE" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders a number root with the generated marker", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :number)) == ["span"]
    assert attr(document, :number, "data-number") == [""]
    assert attr(document, :number, "data-element") == ["number"]
    assert attr(document, :number, "data-part") == ["root"]
    assert attr(document, :number, "data-size") == ["md"]
    assert LazyHTML.text(root(document, :number)) |> String.trim() == "1,234.5"
  end

  test "forwards size, color, animation, class, and global attributes", %{wrapper: wrapper} do
    document = render(wrapper, :composing)

    assert attr(document, :number, "data-size") == ["3xl"]
    assert attr(document, :number, "data-color") == ["success"]
    assert attr(document, :number, "data-animate") == ["roll"]
    assert attr(document, :number, "id") == ["total"]
    assert attr(document, :number, "class") == ["custom"]
    assert attr(document, :number, "data-role") == ["test"]
    assert attr(document, :number, "phx-hook") == ["FlintUI.Number"]
  end

  test "writes a raw color to the root style", %{wrapper: wrapper} do
    document = render(wrapper, :raw_color)
    style = attr(document, :number, "style") |> List.first("")

    assert style =~ "color:"
    assert attr(document, :number, "data-color") == []
  end
end
