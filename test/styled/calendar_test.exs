defmodule FlintUI.Styled.CalendarTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:calendar, ~S'''
      def defaults(assigns) do
        ~H"""
        <.calendar id="availability" />
        """
      end

      def fluid(assigns) do
        ~H"""
        <.calendar id="availability" size="fluid" radius="lg" />
        """
      end

      def scaled(assigns) do
        ~H"""
        <.calendar id="availability" size="lg" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "defaults the size to md", %{wrapper: wrapper} do
    assert attr(render(wrapper, :defaults), :calendar, "data-size") == ["md"]
  end

  test "maps size=\"fluid\" and radius onto the root hook", %{wrapper: wrapper} do
    document = render(wrapper, :fluid)

    assert attr(document, :calendar, "data-size") == ["fluid"]
    assert attr(document, :calendar, "data-radius") == ["lg"]
  end

  test "keeps mapping control scales onto the root hook", %{wrapper: wrapper} do
    assert attr(render(wrapper, :scaled), :calendar, "data-size") == ["lg"]
  end
end
