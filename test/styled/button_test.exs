defmodule FlintUI.Styled.ButtonTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:button, ~S'''
      def trigger(assigns) do
        ~H"""
        <.button trigger>Filters</.button>
        """
      end

      def custom_indicator(assigns) do
        ~H"""
        <.button trigger>
          Filters
          <:indicator><span data-test="custom-indicator">v</span></:indicator>
        </.button>
        """
      end

      ''')

    %{wrapper: wrapper}
  end

  test "forwards trigger and the default indicator", %{wrapper: wrapper} do
    document = render(wrapper, :trigger)

    assert count_part(document, "indicator") == 1
    assert part_attr(document, "indicator", "data-default") == [""]
  end

  test "forwards the indicator slot", %{wrapper: wrapper} do
    document = render(wrapper, :custom_indicator)

    assert count_part(document, "indicator") == 1
    assert FlintUI.TestDOM.count(document, ~s([data-test="custom-indicator"])) == 1
    assert part_attr(document, "indicator", "data-default") == []
  end
end
