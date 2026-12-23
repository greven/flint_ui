defmodule FlintUI.Base.ButtonTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.button>Save</.button>
      """
    end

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

    def link(assigns) do
      ~H"""
      <.button trigger href="/filters">Filters</.button>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.button disabled>Save</.button>
      """
    end

    def loading(assigns) do
      ~H"""
      <.button loading>Save</.button>
      """
    end

    def loading_submit(assigns) do
      ~H"""
      <.button loading type="submit">Save</.button>
      """
    end

    def disabled_link(assigns) do
      ~H"""
      <.button disabled href="/filters">Filters</.button>
      """
    end

    def loading_link(assigns) do
      ~H"""
      <.button loading href="/filters">Filters</.button>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "does not render an indicator by default" do
    document = render(&TestComponent.default/1)

    assert TestDOM.empty?(document, ~s([data-part="indicator"]))
  end

  test "trigger adds the decorative default indicator" do
    document = render(&TestComponent.trigger/1)

    indicator = ~s([data-element="button"] > [data-part="indicator"])
    assert TestDOM.count(document, indicator) == 1
    assert TestDOM.attr(document, indicator, "aria-hidden") == "true"
    assert TestDOM.attr(document, indicator, "data-default") == ""
    assert TestDOM.count(document, "#{indicator} svg") == 1
  end

  test "the indicator slot replaces the default chevron" do
    document = render(&TestComponent.custom_indicator/1)

    indicator = ~s([data-element="button"] > [data-part="indicator"])
    assert TestDOM.count(document, indicator) == 1
    assert TestDOM.count(document, ~s(#{indicator} [data-test="custom-indicator"])) == 1
    assert TestDOM.empty?(document, "#{indicator}[data-default]")
    assert TestDOM.empty?(document, "#{indicator} svg")
  end

  test "links render the indicator too" do
    document = render(&TestComponent.link/1)

    assert TestDOM.count(
             document,
             ~s([data-element="button"] > [data-part="indicator"])
           ) == 1
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.trigger/1, []},
      {&TestComponent.custom_indicator/1, []},
      {&TestComponent.link/1, ["href"]},
      {&TestComponent.disabled/1, []},
      {&TestComponent.loading/1, []},
      {&TestComponent.loading_submit/1, []},
      {&TestComponent.disabled_link/1, []},
      {&TestComponent.loading_link/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Button, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    button = FlintUI.Base.Button

    default = render(&TestComponent.default/1)

    for name <- ~w(disabled loading pending-submit) do
      PartsContract.assert_state(button, default, name, false)
    end

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(button, disabled, "disabled")
    PartsContract.assert_state(button, disabled, "loading", false)

    loading = render(&TestComponent.loading/1)
    PartsContract.assert_state(button, loading, "loading")
    PartsContract.assert_state(button, loading, "pending-submit", false)

    pending_submit = render(&TestComponent.loading_submit/1)
    PartsContract.assert_state(button, pending_submit, "loading")
    PartsContract.assert_state(button, pending_submit, "pending-submit")

    disabled_link = render(&TestComponent.disabled_link/1)
    PartsContract.assert_state(button, disabled_link, "disabled")
    PartsContract.assert_state(button, disabled_link, "loading", false)

    loading_link = render(&TestComponent.loading_link/1)
    PartsContract.assert_state(button, loading_link, "loading")
    PartsContract.assert_state(button, loading_link, "disabled", false)
  end
end
