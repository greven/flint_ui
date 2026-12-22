defmodule FlintUI.Base.TabsTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Account sections">
        <:tab value="profile">Profile</:tab>
        <:tab value="billing">Billing</:tab>
        <:panel value="profile">Profile content</:panel>
        <:panel value="billing">Billing content</:panel>
      </.tabs>
      """
    end

    def focusable_panel(assigns) do
      ~H"""
      <.tabs id="account" value="profile" label="Account sections">
        <:tab value="profile">Profile</:tab>
        <:panel value="profile" focusable>Profile content</:panel>
      </.tabs>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> LazyHTML.from_fragment()
  end

  test "the active tab is the tab stop and the others are not" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attrs(document, ~s([data-part="tab"]), "tabindex") == ["0", "-1"]
  end

  test "panels are not focusable by default" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attrs(document, ~s([data-part="panel"]), "tabindex") == []
  end

  test "a focusable panel receives tabindex 0" do
    document = render(&TestComponent.focusable_panel/1)

    assert TestDOM.attr(document, ~s([data-part="panel"]), "tabindex") == "0"
  end
end
