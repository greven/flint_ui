defmodule FlintUI.Base.TooltipTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.tooltip id="tip" text="Save changes">
        <button type="button">Save</button>
      </.tooltip>
      """
    end

    def positioned(assigns) do
      ~H"""
      <.tooltip id="tip" text="Save changes" placement="bottom" align="end" offset={12} delay={0} arrow>
        <button type="button">Save</button>
      </.tooltip>
      """
    end

    def content_slot(assigns) do
      ~H"""
      <.tooltip id="tip">
        <button type="button">Help</button>
        <:content>Hints are shown on <strong>hover</strong> and on focus.</:content>
      </.tooltip>
      """
    end

    def text_wins(assigns) do
      ~H"""
      <.tooltip id="tip" text="From the attribute">
        <button type="button">Help</button>
        <:content>From the slot</:content>
      </.tooltip>
      """
    end

    def generated_id(assigns) do
      ~H"""
      <.tooltip text="Save changes">
        <button type="button">Save</button>
      </.tooltip>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.tooltip id="tip" text="Save changes" disabled>
        <button type="button">Save</button>
      </.tooltip>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="tooltip"])

  test "renders the root with the hook and closed state" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @root) == 1
    assert TestDOM.attr(document, @root, "id") == "tip"
    assert TestDOM.attr(document, @root, "phx-hook") == "FlintUI.Tooltip"
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.attr(document, @root, "data-state") == "closed"
  end

  test "generates an id when none is given" do
    document = render(&TestComponent.generated_id/1)

    root_id = TestDOM.attr(document, @root, "id")
    assert root_id =~ ~r/^fl-tooltip-/
    assert TestDOM.attr(document, ~s([data-part="content"]), "id") == "#{root_id}-content"
  end

  test "renders the trigger slot and the tooltip content" do
    document = render(&TestComponent.default/1)

    # The default slot stays the first child; the hook wires the trigger on mount.
    assert TestDOM.count(document, ~s(#{@root} > button)) == 1
    assert TestDOM.text(document, ~s(#{@root} > button)) == "Save"

    content = ~s([data-part="content"])
    assert TestDOM.attr(document, content, "id") == "tip-content"
    assert TestDOM.attr(document, content, "role") == "tooltip"
    assert TestDOM.attr(document, content, "popover") == "manual"
    assert TestDOM.attr(document, content, "data-state") == "closed"
    assert TestDOM.text(document, content) == "Save changes"
  end

  test "maps positioning props to data hooks" do
    document = render(&TestComponent.positioned/1)

    assert TestDOM.attr(document, @root, "data-placement") == "bottom"
    assert TestDOM.attr(document, @root, "data-align") == "end"
    assert TestDOM.attr(document, @root, "data-offset") == "12"
    assert TestDOM.attr(document, @root, "data-delay") == "0"

    content = ~s([data-part="content"])
    assert TestDOM.attr(document, content, "data-side") == "bottom"
    assert TestDOM.attr(document, content, "data-align") == "end"

    assert TestDOM.attr(document, ~s([data-part="arrow"]), "aria-hidden") == "true"
  end

  test "omits the arrow by default" do
    document = render(&TestComponent.default/1)

    assert TestDOM.empty?(document, ~s([data-part="arrow"]))
  end

  test "renders the content slot and prefers text over it" do
    document = render(&TestComponent.content_slot/1)
    assert TestDOM.text(document, ~s([data-part="content"])) =~ "Hints are shown on"
    assert TestDOM.count(document, ~s([data-part="content"] strong)) == 1

    document = render(&TestComponent.text_wins/1)
    assert TestDOM.text(document, ~s([data-part="content"])) == "From the attribute"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.positioned/1, []},
      {&TestComponent.content_slot/1, []},
      {&TestComponent.text_wins/1, []},
      {&TestComponent.generated_id/1, []},
      {&TestComponent.disabled/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Tooltip, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    tooltip = FlintUI.Base.Tooltip

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(tooltip, default, "closed")
    PartsContract.assert_state(tooltip, default, "open", false)
    PartsContract.assert_state(tooltip, default, "disabled", false)

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(tooltip, disabled, "disabled")
    PartsContract.assert_state(tooltip, disabled, "closed")

    # The open state is applied by the hook on hover or focus.
    positioned = render(&TestComponent.positioned/1)
    PartsContract.assert_state(tooltip, positioned, "open", false)
  end
end
