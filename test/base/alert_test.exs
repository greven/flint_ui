defmodule FlintUI.Base.AlertTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.alert title="Heads up">Your trial ends in three days.</.alert>
      """
    end

    def danger(assigns) do
      ~H"""
      <.alert intent="danger" title="Failure">We could not save your changes.</.alert>
      """
    end

    def with_actions(assigns) do
      ~H"""
      <.alert title="Storage almost full">
        You have used 90% of your plan.
        <:actions>
          <button type="button">Upgrade</button>
        </:actions>
      </.alert>
      """
    end

    def with_icon(assigns) do
      ~H"""
      <.alert>
        <:icon><span data-test="custom-icon">!</span></:icon>
        Body
      </.alert>
      """
    end

    def closable(assigns) do
      ~H"""
      <.alert id="billing-alert" show_close close_label="Close billing notice" title="Billing">
        Your trial ends in three days.
      </.alert>
      """
    end

    def horizontal(assigns) do
      ~H"""
      <.alert orientation="horizontal">Body</.alert>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a status region with title and body by default" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="alert"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "role") == "status"
    assert TestDOM.attr(document, root, "data-orientation") == "vertical"
    assert TestDOM.empty?(document, ~s(#{root}[data-intent]))
    assert TestDOM.text(document, ~s([data-part="title"])) == "Heads up"
    assert TestDOM.text(document, ~s([data-part="body"])) == "Your trial ends in three days."
  end

  test "danger intent defaults to alert role and exposes the intent hook" do
    document = render(&TestComponent.danger/1)
    root = ~s([data-element="alert"])

    assert TestDOM.attr(document, root, "data-intent") == "danger"
    assert TestDOM.attr(document, root, "role") == "alert"
  end

  test "renders the actions slot below the body" do
    document = render(&TestComponent.with_actions/1)

    assert TestDOM.count(document, ~s([data-part="actions"])) == 1
    assert TestDOM.text(document, ~s([data-part="actions"])) =~ "Upgrade"
  end

  test "renders an explicit icon slot" do
    document = render(&TestComponent.with_icon/1)

    assert TestDOM.count(document, ~s([data-part="icon"])) == 1
    assert TestDOM.count(document, ~s([data-test="custom-icon"])) == 1
  end

  test "renders a close button with an accessible name" do
    document = render(&TestComponent.closable/1)
    close = ~s([data-part="close"])

    assert TestDOM.attr(document, close, "aria-label") == "Close billing notice"
    assert TestDOM.attr(document, ~s([data-element="alert"]), "id") == "billing-alert"
  end

  test "orientation is forwarded to the root hook" do
    document = render(&TestComponent.horizontal/1)

    assert TestDOM.attr(document, ~s([data-element="alert"]), "data-orientation") == "horizontal"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.danger/1, []},
      {&TestComponent.with_actions/1, []},
      {&TestComponent.with_icon/1, []},
      {&TestComponent.closable/1, []},
      {&TestComponent.horizontal/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Alert, document, ignore: ignore)
    end
  end
end
