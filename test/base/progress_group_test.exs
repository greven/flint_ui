defmodule FlintUI.Base.ProgressGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.progress_group max={128} label="Storage">
        <:segment value={42} label="Compute" />
        <:segment value={18} label="Storage" />
        <:segment value={9} label="Bandwidth" />
      </.progress_group>
      """
    end

    def with_status(assigns) do
      ~H"""
      <.progress_group max={100} label="Storage" show_status>
        <:segment value={42} label="Compute" />
        <:segment value={18} label="Storage" />
      </.progress_group>
      """
    end

    def vertical(assigns) do
      ~H"""
      <.progress_group max={100} label="Storage" orientation="vertical">
        <:segment value={42} label="Compute" />
      </.progress_group>
      """
    end

    def with_colors(assigns) do
      ~H"""
      <.progress_group max={100} label="Storage">
        <:segment value={42} label="Compute" color="primary" />
        <:segment value={18} label="Storage" color="info" />
      </.progress_group>
      """
    end

    def with_icon(assigns) do
      ~H"""
      <.progress_group max={100} label="Storage">
        <:segment value={42} label="Compute" icon="lucide-database" />
        <:segment value={18} label="Storage" />
      </.progress_group>
      """
    end

    def custom_status(assigns) do
      ~H"""
      <.progress_group max={100} label="Storage">
        <:segment value={42} label="Compute" />
        <:status><span data-test="custom-status">60%</span></:status>
      </.progress_group>
      """
    end

    def segment_attrs(assigns) do
      ~H"""
      <.progress_group max={100} label="Storage">
        <:segment value={42} label="Compute" class="fl-rounded-full" style="--seg: 1" />
      </.progress_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "reports the summed value and ratio on the progressbar root" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="progress_group"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "role") == "progressbar"
    assert TestDOM.attr(document, root, "aria-valuemin") == "0"
    assert TestDOM.attr(document, root, "aria-valuemax") == "128"
    assert TestDOM.attr(document, root, "aria-valuenow") == "69"
    assert TestDOM.attr(document, root, "aria-valuetext") == "54%"
    assert TestDOM.attr(document, root, "aria-label") == "Storage"
    assert TestDOM.attr(document, root, "data-orientation") == "horizontal"
  end

  test "renders one segment per slot and a legend row per segment" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, ~s([data-part="segment"])) == 3
    assert TestDOM.count(document, ~s([data-part="item"])) == 3
    assert TestDOM.count(document, ~s([data-part="dot"])) == 3

    legend = TestDOM.text(document, ~s([data-part="legend"]))
    assert legend =~ "Compute"
    assert legend =~ "Storage"
    assert legend =~ "Bandwidth"
  end

  test "show_status renders the summed percentage above the bar" do
    document = render(&TestComponent.with_status/1)
    status = ~s([data-part="status"])

    assert TestDOM.text(document, status) == "60%"
    assert TestDOM.attr(document, status, "aria-hidden") == "true"
  end

  test "a vertical group sets aria-orientation" do
    document = render(&TestComponent.vertical/1)
    root = ~s([data-element="progress_group"])

    assert TestDOM.attr(document, root, "data-orientation") == "vertical"
    assert TestDOM.attr(document, root, "aria-orientation") == "vertical"
  end

  test "carries each segment's color on the bar and the legend row" do
    document = render(&TestComponent.with_colors/1)

    assert TestDOM.attrs(document, ~s([data-part="segment"]), "data-color") == ["primary", "info"]
    assert TestDOM.attrs(document, ~s([data-part="item"]), "data-color") == ["primary", "info"]
  end

  test "every rendered part attribute is declared in the schema" do
    # `class` mirrors the public prop; HEEx renders it even when empty.
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.with_status/1, ["class"]},
      {&TestComponent.vertical/1, ["class"]},
      {&TestComponent.with_colors/1, ["class"]},
      {&TestComponent.with_icon/1, ["class"]},
      {&TestComponent.custom_status/1, ["class"]},
      {&TestComponent.segment_attrs/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.ProgressGroup, document, ignore: ignore)
    end
  end
end
