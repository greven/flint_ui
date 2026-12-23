defmodule FlintUI.Base.ProgressRingTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.progress_ring value={40} label="Upload progress" />
      """
    end

    def with_status(assigns) do
      ~H"""
      <.progress_ring value={40} show_status />
      """
    end

    def indeterminate(assigns) do
      ~H"""
      <.progress_ring label="Uploading" />
      """
    end

    def with_steps(assigns) do
      ~H"""
      <.progress_ring value={2} max={["Waiting", "Cloning", "Migrating", "Deploying", "Done"]} />
      """
    end

    def clamped(assigns) do
      ~H"""
      <.progress_ring value={150} />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the progressbar role and the current percentage" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="progress_ring"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "role") == "progressbar"
    assert TestDOM.attr(document, root, "aria-valuemin") == "0"
    assert TestDOM.attr(document, root, "aria-valuemax") == "100"
    assert TestDOM.attr(document, root, "aria-valuenow") == "40"
    assert TestDOM.attr(document, root, "aria-valuetext") == "40%"
    assert TestDOM.attr(document, root, "aria-label") == "Upload progress"
    assert TestDOM.attr(document, root, "data-state") == nil
  end

  test "renders the svg, track, and segment as decorative" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attr(document, ~s([data-part="svg"]), "aria-hidden") == "true"
    assert TestDOM.attr(document, ~s([data-part="track"]), "aria-hidden") == "true"
    assert TestDOM.attr(document, ~s([data-part="segment"]), "aria-hidden") == "true"
  end

  test "show_status renders the percentage in the ring centre" do
    document = render(&TestComponent.with_status/1)
    status = ~s([data-part="status"])

    assert TestDOM.text(document, status) == "40%"
    assert TestDOM.attr(document, status, "aria-hidden") == "true"
  end

  test "an indeterminate ring omits the value attributes" do
    document = render(&TestComponent.indeterminate/1)
    root = ~s([data-element="progress_ring"])

    assert TestDOM.attr(document, root, "data-state") == "indeterminate"
    assert TestDOM.attr(document, root, "aria-valuenow") == nil
    assert TestDOM.attr(document, root, "aria-valuetext") == nil
    assert TestDOM.empty?(document, ~s([data-part="status"]))
  end

  test "clamps values outside the scale" do
    document = render(&TestComponent.clamped/1)
    root = ~s([data-element="progress_ring"])

    assert TestDOM.attr(document, root, "aria-valuenow") == "100"
    assert TestDOM.attr(document, root, "aria-valuetext") == "100%"
  end

  test "step labels replace the percentage in aria-valuetext" do
    document = render(&TestComponent.with_steps/1)
    root = ~s([data-element="progress_ring"])

    assert TestDOM.attr(document, root, "aria-valuemax") == "4"
    assert TestDOM.attr(document, root, "aria-valuenow") == "2"
    assert TestDOM.attr(document, root, "aria-valuetext") == "Migrating"

    assert TestDOM.count(document, ~s([data-part="step"])) == 5

    active = TestDOM.query(document, ~s([data-part="step"][data-active]))
    assert LazyHTML.text(active) |> String.trim() == "Migrating"
  end

  test "every rendered part attribute is declared in the schema" do
    # `class` mirrors the public prop; HEEx renders it even when empty.
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.with_status/1, ["class"]},
      {&TestComponent.indeterminate/1, ["class"]},
      {&TestComponent.with_steps/1, ["class"]},
      {&TestComponent.clamped/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.ProgressRing, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    ring = FlintUI.Base.ProgressRing

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(ring, default, "indeterminate", false)
    PartsContract.assert_state(ring, default, "active step", false)

    indeterminate = render(&TestComponent.indeterminate/1)
    PartsContract.assert_state(ring, indeterminate, "indeterminate")
    PartsContract.assert_state(ring, indeterminate, "active step", false)

    steps = render(&TestComponent.with_steps/1)
    PartsContract.assert_state(ring, steps, "active step")
    PartsContract.assert_state(ring, steps, "indeterminate", false)
  end
end
