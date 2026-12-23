defmodule FlintUI.Base.ProgressTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.progress value={40} />
      """
    end

    def with_label(assigns) do
      ~H"""
      <.progress value={40} label="Upload progress" show_status />
      """
    end

    def with_max(assigns) do
      ~H"""
      <.progress value={3} max={4} />
      """
    end

    def indeterminate(assigns) do
      ~H"""
      <.progress label="Uploading" />
      """
    end

    def vertical(assigns) do
      ~H"""
      <.progress value={40} orientation="vertical" />
      """
    end

    def with_steps(assigns) do
      ~H"""
      <.progress
        value={2}
        max={["Waiting", "Cloning", "Migrating", "Deploying", "Done"]}
        label="Deployment"
      />
      """
    end

    def custom_status(assigns) do
      ~H"""
      <.progress value={40}>
        <:status>Almost there</:status>
      </.progress>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a progressbar with ARIA value attributes" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="progress"])

    assert TestDOM.attr(document, root, "role") == "progressbar"
    assert TestDOM.attr(document, root, "aria-valuemin") == "0"
    assert TestDOM.attr(document, root, "aria-valuemax") == "100"
    assert TestDOM.attr(document, root, "aria-valuenow") == "40"
    assert TestDOM.attr(document, root, "aria-valuetext") == "40%"
    assert TestDOM.attr(document, root, "data-orientation") == "horizontal"
    assert TestDOM.attr(document, root, "data-state") == nil
  end

  test "uses max as the scale and reports the ratio" do
    document = render(&TestComponent.with_max/1)
    root = ~s([data-element="progress"])

    assert TestDOM.attr(document, root, "aria-valuemax") == "4"
    assert TestDOM.attr(document, root, "aria-valuenow") == "3"
    assert TestDOM.attr(document, root, "aria-valuetext") == "75%"
  end

  test "renders an indeterminate bar when value is omitted" do
    document = render(&TestComponent.indeterminate/1)
    root = ~s([data-element="progress"])

    assert TestDOM.attr(document, root, "data-state") == "indeterminate"
    assert TestDOM.attr(document, root, "aria-valuenow") == nil
    assert TestDOM.attr(document, root, "aria-valuetext") == nil
  end

  test "renders a visible label that names the bar and a status" do
    document = render(&TestComponent.with_label/1)
    root = ~s([data-element="progress"])

    label_id = TestDOM.attr(document, ~s([data-part="label"]), "id")
    assert TestDOM.text(document, ~s([data-part="label"])) == "Upload progress"
    assert TestDOM.attr(document, root, "aria-labelledby") == label_id
    assert TestDOM.text(document, ~s([data-part="status"])) == "40%"
    assert TestDOM.attr(document, ~s([data-part="status"]), "aria-hidden") == "true"
  end

  test "renders custom content from the :status slot instead of the percentage" do
    document = render(&TestComponent.custom_status/1)

    assert TestDOM.text(document, ~s([data-part="status"])) == "Almost there"
    assert TestDOM.attr(document, ~s([data-part="status"]), "aria-hidden") == nil
  end

  test "marks a vertical bar and fills on the block axis" do
    document = render(&TestComponent.vertical/1)
    root = ~s([data-element="progress"])

    assert TestDOM.attr(document, root, "data-orientation") == "vertical"
    assert TestDOM.attr(document, root, "aria-orientation") == "vertical"
  end

  test "renders step labels when max is a list" do
    document = render(&TestComponent.with_steps/1)
    root = ~s([data-element="progress"])

    assert TestDOM.attr(document, root, "aria-valuemax") == "4"
    assert TestDOM.attr(document, root, "aria-valuetext") == "Migrating"
    assert TestDOM.count(document, ~s([data-part="step"])) == 5
    assert TestDOM.count(document, ~s([data-part="step"][data-active])) == 1
    assert TestDOM.text(document, ~s([data-part="step"][data-active])) == "Migrating"
  end

  test "every rendered part attribute is declared in the schema" do
    # `class` mirrors the public prop; HEEx renders it even when empty.
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.with_label/1, ["class"]},
      {&TestComponent.with_max/1, ["class"]},
      {&TestComponent.indeterminate/1, ["class"]},
      {&TestComponent.vertical/1, ["class"]},
      {&TestComponent.with_steps/1, ["class"]},
      {&TestComponent.custom_status/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Progress, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    progress = FlintUI.Base.Progress

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(progress, default, "indeterminate", false)
    PartsContract.assert_state(progress, default, "active step", false)

    indeterminate = render(&TestComponent.indeterminate/1)
    PartsContract.assert_state(progress, indeterminate, "indeterminate")
    PartsContract.assert_state(progress, indeterminate, "active step", false)

    steps = render(&TestComponent.with_steps/1)
    PartsContract.assert_state(progress, steps, "active step")
    PartsContract.assert_state(progress, steps, "indeterminate", false)
  end
end
