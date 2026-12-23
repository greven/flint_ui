defmodule FlintUI.Base.ToggleTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.toggle>Bold</.toggle>
      """
    end

    def toggled(assigns) do
      ~H"""
      <.toggle toggled>Bold</.toggle>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.toggle disabled>Bold</.toggle>
      """
    end

    def loading(assigns) do
      ~H"""
      <.toggle loading>Bold</.toggle>
      """
    end

    def pending_submit(assigns) do
      ~H"""
      <.toggle loading type="submit">Save</.toggle>
      """
    end

    def submit(assigns) do
      ~H"""
      <.toggle type="submit">Save</.toggle>
      """
    end

    def with_click(assigns) do
      ~H"""
      <.toggle phx-click="toggle-bold">Bold</.toggle>
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.toggle name="bold" value="on" aria-label="Bold">Bold</.toggle>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @root ~s([data-element="toggle"])

  test "renders a native button with a safe default type" do
    document = render(&TestComponent.default/1)

    root = TestDOM.query(document, @root)
    assert LazyHTML.tag(root) == ["button"]
    assert TestDOM.attr(document, @root, "type") == "button"
    assert TestDOM.attr(document, @root, "data-part") == "root"
    assert TestDOM.text(document, @root) == "Bold"
  end

  test "reflects the toggled state with aria-pressed and data-state" do
    document = render(&TestComponent.default/1)
    assert TestDOM.attr(document, @root, "aria-pressed") == "false"
    assert TestDOM.attr(document, @root, "data-state") == "off"

    document = render(&TestComponent.toggled/1)
    assert TestDOM.attr(document, @root, "aria-pressed") == "true"
    assert TestDOM.attr(document, @root, "data-state") == "on"
  end

  test "reflects the disabled state" do
    document = render(&TestComponent.disabled/1)

    assert TestDOM.attr(document, @root, "disabled") == ""
    assert TestDOM.attr(document, @root, "data-disabled") == ""
  end

  test "loading is pending, not disabled" do
    document = render(&TestComponent.loading/1)

    assert TestDOM.attr(document, @root, "data-loading") == ""
    assert TestDOM.attr(document, @root, "aria-busy") == "true"
    assert TestDOM.attr(document, @root, "aria-disabled") == "true"
    assert TestDOM.attr(document, @root, "disabled") == nil
    assert TestDOM.attr(document, @root, "data-disabled") == nil
  end

  test "a pending submit toggle does not submit the form" do
    document = render(&TestComponent.pending_submit/1)

    assert TestDOM.attr(document, @root, "type") == "button"
    assert TestDOM.attr(document, @root, "data-pending-submit") == ""
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.toggled/1, []},
      {&TestComponent.disabled/1, []},
      {&TestComponent.loading/1, []},
      {&TestComponent.pending_submit/1, []},
      {&TestComponent.submit/1, []},
      {&TestComponent.with_click/1, []},
      # caller globals passing through :rest
      {&TestComponent.with_rest/1, ["name", "value", "aria-label"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Toggle, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    toggle = FlintUI.Base.Toggle

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(toggle, default, "off")
    PartsContract.assert_state(toggle, default, "on", false)

    for name <- ~w(disabled loading pending-submit) do
      PartsContract.assert_state(toggle, default, name, false)
    end

    toggled = render(&TestComponent.toggled/1)
    PartsContract.assert_state(toggle, toggled, "on")
    PartsContract.assert_state(toggle, toggled, "off", false)

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(toggle, disabled, "disabled")
    PartsContract.assert_state(toggle, disabled, "off")
    PartsContract.assert_state(toggle, disabled, "on", false)
    PartsContract.assert_state(toggle, disabled, "loading", false)
    PartsContract.assert_state(toggle, disabled, "pending-submit", false)

    loading = render(&TestComponent.loading/1)
    PartsContract.assert_state(toggle, loading, "loading")
    PartsContract.assert_state(toggle, loading, "off")
    PartsContract.assert_state(toggle, loading, "disabled", false)
    PartsContract.assert_state(toggle, loading, "pending-submit", false)

    pending_submit = render(&TestComponent.pending_submit/1)
    PartsContract.assert_state(toggle, pending_submit, "loading")
    PartsContract.assert_state(toggle, pending_submit, "pending-submit")
    PartsContract.assert_state(toggle, pending_submit, "disabled", false)

    submit = render(&TestComponent.submit/1)
    PartsContract.assert_state(toggle, submit, "off")
    PartsContract.assert_state(toggle, submit, "loading", false)
    PartsContract.assert_state(toggle, submit, "pending-submit", false)
  end
end
