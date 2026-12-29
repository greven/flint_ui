defmodule FlintUI.Base.CloseButtonTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.close_button />
      """
    end

    def labelled(assigns) do
      ~H"""
      <.close_button label="Close settings" />
      """
    end

    def custom_content(assigns) do
      ~H"""
      <.close_button label="Dismiss">
        <span data-test="custom-close">x</span>
      </.close_button>
      """
    end

    def with_click(assigns) do
      ~H"""
      <.close_button label="Dismiss" phx-click="dismiss" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a native button with an explicit accessible name" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="close_button"])

    assert TestDOM.count(document, ~s(button[data-element="close_button"])) == 1
    assert TestDOM.attr(document, root, "type") == "button"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "aria-label") == "Close"
  end

  test "falls back to a decorative glyph when the slot is empty" do
    document = render(&TestComponent.default/1)
    icon = ~s(svg[data-part="close-icon"])

    assert TestDOM.count(document, icon) == 1
    assert TestDOM.attr(document, icon, "aria-hidden") == "true"
  end

  test "forwards the custom label" do
    document = render(&TestComponent.labelled/1)

    assert TestDOM.attr(document, ~s([data-element="close_button"]), "aria-label") ==
             "Close settings"
  end

  test "renders slot content instead of the fallback glyph" do
    document = render(&TestComponent.custom_content/1)

    assert TestDOM.count(document, ~s([data-test="custom-close"])) == 1
    assert TestDOM.empty?(document, ~s([data-part="close-icon"]))
    assert TestDOM.attr(document, ~s([data-element="close_button"]), "aria-label") == "Dismiss"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.labelled/1, []},
      {&TestComponent.custom_content/1, []},
      {&TestComponent.with_click/1, ["phx-click"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.CloseButton, document, ignore: ignore)
    end
  end
end
