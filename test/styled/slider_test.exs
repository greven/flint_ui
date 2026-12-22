defmodule FlintUI.Styled.SliderTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:slider, ~S'''
      def basic(assigns) do
        ~H"""
        <.slider
          id="volume"
          name="volume"
          label="Volume"
          value={@value}
          size={@size}
          color={@color}
          class={@class}
        />
        """
      end

      def range(assigns) do
        ~H"""
        <.slider
          id="price"
          name="price"
          label="Price range"
          range
          min="0"
          max="8"
          min_value="2"
          max_value="6"
          size={@size}
          color={@color}
        />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp defaults(overrides \\ %{}) do
    Map.merge(
      %{
        value: 40,
        size: "md",
        color: "primary",
        class: nil
      },
      Map.new(overrides)
    )
  end

  test "maps styled props onto the field root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert attr(document, :slider, "data-slider") == [""]
    assert attr(document, :slider, "data-size") == ["md"]
    assert attr(document, :slider, "data-color") == ["primary"]
  end

  test "maps size and color overrides", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", color: "success"))

    assert attr(document, :slider, "data-size") == ["lg"]
    assert attr(document, :slider, "data-color") == ["success"]
  end

  test "writes a raw color to the root CSS input", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(color: "#1D72FE"))

    assert attr(document, :slider, "data-color") == []
    assert attr(document, :slider, "style") |> Enum.join() =~ "--fl-slider-color: #1D72FE"
  end

  test "keeps the root hooks off the native input", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", color: "danger"))

    assert part_attr(document, "input", "data-size") == []
    assert part_attr(document, "input", "data-color") == []
  end

  test "renders a range with both thumbs", %{wrapper: wrapper} do
    document = render(wrapper, :range, defaults(size: "lg", color: "success"))

    assert attr(document, :slider, "data-range") == [""]
    assert attr(document, :slider, "data-size") == ["lg"]
    assert attr(document, :slider, "data-color") == ["success"]
    assert part_attr(document, "input", "value") == ["2", "6"]
  end
end
