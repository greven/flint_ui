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
          locale="pt-BR"
          class="custom"
        />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders a time root with the styled marker", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :relative_time)) == ["time"]
    assert attr(document, :relative_time, "data-relative_time") == [""]
    assert attr(document, :relative_time, "data-element") == ["relative_time"]
    assert attr(document, :relative_time, "datetime") == ["2024-06-15T09:00:00Z"]
  end

  test "forwards format, locale, and class", %{wrapper: wrapper} do
    document = render(wrapper, :composing)

    assert attr(document, :relative_time, "datetime") == ["2024-06-15T09:00:00Z"]
    assert attr(document, :relative_time, "lang") == ["pt-BR"]
    assert attr(document, :relative_time, "class") == ["custom"]
  end
end
