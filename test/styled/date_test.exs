defmodule FlintUI.Styled.DateTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:date, ~S'''
      def defaults(assigns) do
        ~H"""
        <.date value={~D[2024-06-15]} />
        """
      end

      def formatted(assigns) do
        ~H"""
        <.date value={~D[2024-06-15]} format="long" locale="en-US" class="extra" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "adds the styled marker and renders a time element", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    root = root(document, :date)
    assert LazyHTML.tag(root) == ["time"]
    assert attr(document, :date, "data-date") == [""]
    assert attr(document, :date, "datetime") == ["2024-06-15"]
    assert LazyHTML.text(root) |> String.trim() == "Jun 15, 2024"
  end

  test "forwards format, locale, and class to the base component", %{wrapper: wrapper} do
    document = render(wrapper, :formatted)

    assert attr(document, :date, "data-date") == [""]
    assert attr(document, :date, "lang") == ["en-US"]
    assert attr(document, :date, "class") == ["extra"]
    assert document |> root(:date) |> LazyHTML.text() |> String.trim() == "June 15, 2024"
  end
end
