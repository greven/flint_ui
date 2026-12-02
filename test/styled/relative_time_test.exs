defmodule FlintUI.Styled.RelativeTimeTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:relative_time, ~S'''
      def defaults(assigns) do
        ~H"""
        <.relative_time at={~U[2024-06-15 09:00:00Z]} now={~U[2024-06-15 12:00:00Z]} />
        """
      end

      def composing(assigns) do
        ~H"""
        <.relative_time
          at={~U[2024-06-15 09:00:00Z]}
          now={~U[2024-06-15 12:00:00Z]}
          format="short"
          numeric="always"
          locale="pt-BR"
          class="custom"
          data-role="test"
        />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp text(document) do
    document
    |> root(:relative_time)
    |> LazyHTML.text()
    |> String.trim()
  end

  test "renders a time root with the generated marker", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :relative_time)) == ["time"]
    assert attr(document, :relative_time, "data-relative_time") == [""]
    assert attr(document, :relative_time, "data-element") == ["relative_time"]
    assert attr(document, :relative_time, "data-part") == ["root"]
    assert attr(document, :relative_time, "datetime") == ["2024-06-15T09:00:00Z"]
    assert text(document) == "3 hours ago"
  end

  test "forwards format, numeric, locale, class, and global attributes", %{wrapper: wrapper} do
    document = render(wrapper, :composing)

    assert attr(document, :relative_time, "datetime") == ["2024-06-15T09:00:00Z"]
    assert attr(document, :relative_time, "lang") == ["pt-BR"]
    assert attr(document, :relative_time, "class") == ["custom"]
    assert attr(document, :relative_time, "data-role") == ["test"]
    assert text(document) == "3 hr. ago"
  end
end
