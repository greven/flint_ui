defmodule FlintUI.Base.SliderTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.slider id="volume" name="volume" label="Volume" min="0" max="100" value="40" />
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
        max="1000"
        min_value="200"
        max_value="800"
      />
      """
    end

    def markers_and_tooltip(assigns) do
      ~H"""
      <.slider
        id="quality"
        name="quality"
        label="Quality"
        min="0"
        max="4"
        value="2"
        show_markers
        show_tooltip
      />
      """
    end

    def states(assigns) do
      ~H"""
      <.slider id="volume" name="volume" label="Volume" value="40" disabled readonly required />
      """
    end

    def described(assigns) do
      ~H"""
      <.slider id="volume" name="volume" label="Volume" value="40" errors={["out of range"]} />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="slider"])
  @input ~s([data-part="input"])

  test "renders the root hook, the label, and a single native range input" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @root) == 1
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.attr(document, @root, "phx-hook") == "FlintUI.Slider"
    assert TestDOM.attr(document, @root, "data-range") == nil
    assert TestDOM.attr(document, @root, "data-orientation") == "horizontal"
    assert TestDOM.attr(document, @root, "data-disabled") == nil
    assert TestDOM.attr(document, @root, "data-invalid") == nil

    # The label points at the single input.
    assert TestDOM.attr(document, ~s([data-part="label"]), "for") == "volume-input"
    assert TestDOM.text(document, ~s([data-part="label_text"])) == "Volume"

    assert TestDOM.count(document, @input) == 1
    assert TestDOM.attr(document, @input, "type") == "range"
    assert TestDOM.attr(document, @input, "id") == "volume-input"
    assert TestDOM.attr(document, @input, "name") == "volume"
    assert TestDOM.attr(document, @input, "min") == "0"
    assert TestDOM.attr(document, @input, "max") == "100"
    assert TestDOM.attr(document, @input, "value") == "40"

    # The track and fill are decorative.
    assert TestDOM.attr(document, ~s([data-part="track"]), "aria-hidden") == "true"
    assert TestDOM.attr(document, ~s([data-part="indicator"]), "aria-hidden") == "true"
  end

  test "range mode renders two thumbs that submit a list" do
    document = render(&TestComponent.range/1)

    assert TestDOM.attr(document, @root, "data-range") == ""
    assert TestDOM.attr(document, ~s([data-part="control"]), "data-range") == ""
    # The label cannot point at both thumbs in range mode.
    assert TestDOM.attr(document, ~s([data-part="label"]), "for") == nil

    assert TestDOM.count(document, @input) == 2

    min = ~s(#{@input}[data-thumb="min"])
    max = ~s(#{@input}[data-thumb="max"])
    assert TestDOM.attr(document, min, "id") == "price-min"
    assert TestDOM.attr(document, max, "id") == "price-max"
    assert TestDOM.attr(document, min, "name") == "price[]"
    assert TestDOM.attr(document, max, "name") == "price[]"
    assert TestDOM.attr(document, min, "value") == "200"
    assert TestDOM.attr(document, max, "value") == "800"
    assert TestDOM.attr(document, min, "aria-label") == "Price range minimum"
    assert TestDOM.attr(document, max, "aria-label") == "Price range maximum"
  end

  test "show_markers and show_tooltip render decorative parts" do
    document = render(&TestComponent.markers_and_tooltip/1)

    assert TestDOM.attr(document, @root, "data-show-markers") == ""
    assert TestDOM.attr(document, @root, "data-show-tooltip") == ""

    assert TestDOM.attr(document, ~s([data-part="markers"]), "aria-hidden") == "true"
    # One marker per step from min to max (0..4 -> 5 markers).
    assert TestDOM.count(document, ~s([data-part="marker"])) == 5
    assert TestDOM.attr(document, ~s([data-part="marker"]), "aria-hidden") == "true"

    assert TestDOM.count(document, ~s([data-part="tooltip"])) == 1
    assert TestDOM.attr(document, ~s([data-part="tooltip"]), "aria-hidden") == "true"
    assert TestDOM.text(document, ~s([data-part="tooltip"])) == "2"
  end

  test "disabled, readonly, and required map to data hooks and input attributes" do
    document = render(&TestComponent.states/1)

    assert TestDOM.attr(document, @root, "data-disabled") == ""
    assert TestDOM.attr(document, @root, "data-readonly") == ""
    assert TestDOM.attr(document, @root, "data-required") == ""

    assert TestDOM.attr(document, @input, "disabled") == ""
    assert TestDOM.attr(document, @input, "required") == ""
    assert TestDOM.attr(document, @input, "aria-readonly") == "true"
  end

  test "errors set aria-invalid on the input and render error parts" do
    document = render(&TestComponent.described/1)

    assert TestDOM.attr(document, @root, "data-invalid") == ""
    assert TestDOM.attr(document, @input, "aria-invalid") == "true"
    assert TestDOM.attr(document, @input, "aria-describedby") == "volume-error-1"

    assert TestDOM.count(document, ~s([data-part="error"])) == 1
    assert TestDOM.text(document, ~s([data-part="error"])) =~ "out of range"
  end
end
