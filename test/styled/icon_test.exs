defmodule FlintUI.Styled.IconTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:icon, ~S'''
      def defaults(assigns) do
        ~H"""
        <.icon name="lucide-bell" />
        """
      end

      def tile(assigns) do
        ~H"""
        <.icon name="lucide-bell" variant="soft" shape="circle" color="primary" size="lg" label="Alerts" />
        """
      end

      def raw_color(assigns) do
        ~H"""
        <.icon name="lucide-bell" variant="outline" shape="square" color="#1D72FE" />
        """
      end

      def spinning(assigns) do
        ~H"""
        <.icon name="lucide-bell" variant="soft" class="fl-animate-spin" />
        """
      end

      def subtle(assigns) do
        ~H"""
        <.icon name="lucide-bell" variant="subtle" shape="circle" color="primary" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "keeps the plain icon by default", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :icon, "data-variant") == []
    assert attr(document, :icon, "data-shape") == []
    assert attr(document, :icon, "data-size") == ["md"]
  end

  test "maps the tile props onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :tile)

    assert attr(document, :icon, "data-variant") == ["soft"]
    assert attr(document, :icon, "data-shape") == ["circle"]
    assert attr(document, :icon, "data-color") == ["primary"]
    assert attr(document, :icon, "data-size") == ["lg"]

    assert document
           |> root(:icon)
           |> LazyHTML.attribute("aria-label") == ["Alerts"]
  end

  test "writes raw colors to the tile inputs", %{wrapper: wrapper} do
    document = render(wrapper, :raw_color)

    assert attr(document, :icon, "data-color") == []

    assert style_var(document, ~s([data-element="icon"]), "--fl-icon-color") == "#1D72FE"
  end

  test "applies the class to the glyph instead of the tile", %{wrapper: wrapper} do
    document = render(wrapper, :spinning)

    assert document
           |> LazyHTML.query(~s([data-element="icon"][data-variant]))
           |> LazyHTML.attribute("class") == []

    assert document
           |> LazyHTML.query(~s([data-element="icon"][data-variant] > [data-element="icon"]))
           |> LazyHTML.attribute("class")
           |> Enum.any?(&(&1 =~ "fl-animate-spin"))
  end

  test "maps the subtle variant onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :subtle)

    assert attr(document, :icon, "data-variant") == ["subtle"]
    assert attr(document, :icon, "data-shape") == ["circle"]
    assert attr(document, :icon, "data-color") == ["primary"]
  end
end
