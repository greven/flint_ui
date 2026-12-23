defmodule FlintUI.Base.ModalTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.modal id="invite">
        <:title>Invite teammate</:title>
        <:description>Send an invitation to join the workspace.</:description>
        <p>Body</p>
        <:footer><button type="button">Cancel</button></:footer>
      </.modal>
      """
    end

    def opened(assigns) do
      ~H"""
      <.modal id="invite" opened role="alertdialog" show_close={false}>
        <:title>Archive project?</:title>
        <p>This cannot be undone.</p>
      </.modal>
      """
    end

    def named(assigns) do
      ~H"""
      <.modal id="named" aria_label="Account settings">
        <p>Body</p>
      </.modal>
      """
    end

    def custom_close(assigns) do
      ~H"""
      <.modal id="custom">
        <:close><span id="custom-close">x</span></:close>
        Body
      </.modal>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a native dialog with the modal identity and state hooks" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="modal"])

    assert TestDOM.attr(document, root, "id") == "invite"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Modal"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-state") == "closed"
    assert TestDOM.attr(document, root, "data-opened") == "false"
    assert TestDOM.attr(document, root, "role") == "dialog"
    assert TestDOM.attr(document, root, "aria-modal") == "true"
  end

  test "wires the title and description as the dialog name and description" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="modal"])

    assert TestDOM.attr(document, ~s([data-part="title"]), "id") == "invite-title"
    assert TestDOM.attr(document, ~s([data-part="description"]), "id") == "invite-description"
    assert TestDOM.attr(document, root, "aria-labelledby") == "invite-title"
    assert TestDOM.attr(document, root, "aria-describedby") == "invite-description"
  end

  test "renders the default close button" do
    document = render(&TestComponent.default/1)
    close = ~s([data-part="close"])

    assert TestDOM.attr(document, close, "type") == "button"
    assert TestDOM.attr(document, close, "aria-label") == "Close"
  end

  test "honours an explicit accessible name" do
    document = render(&TestComponent.named/1)
    root = ~s([data-element="modal"])

    assert TestDOM.attr(document, root, "aria-label") == "Account settings"
    assert TestDOM.attr(document, root, "aria-labelledby") == nil
  end

  test "maps the open state and role when configured" do
    document = render(&TestComponent.opened/1)
    root = ~s([data-element="modal"])

    assert TestDOM.attr(document, root, "data-opened") == "true"
    assert TestDOM.attr(document, root, "role") == "alertdialog"
    assert TestDOM.empty?(document, ~s([data-part="close"]))
  end

  test "uses the close slot instead of the fallback glyph" do
    document = render(&TestComponent.custom_close/1)

    assert TestDOM.text(document, ~s([data-part="close"])) |> String.trim() == "x"
    assert TestDOM.count(document, ~s([data-part="close"] #custom-close)) == 1
  end

  test "every rendered part attribute is declared in the schema" do
    # The built-in close button is a nested FlintUI.Base.close_button: its
    # `type` and `aria-label` (from `close_label`) are its own contract.
    close_button_attrs = ["type", "aria-label"]

    scenarios = [
      {&TestComponent.default/1, close_button_attrs},
      {&TestComponent.opened/1, []},
      {&TestComponent.named/1, close_button_attrs},
      {&TestComponent.custom_close/1, close_button_attrs}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Modal, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    modal = FlintUI.Base.Modal

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(modal, default, "closed")
    PartsContract.assert_state(modal, default, "open", false)

    # The hook owns the open state; the server always renders the dialog closed.
    opened = render(&TestComponent.opened/1)
    PartsContract.assert_state(modal, opened, "closed")
    PartsContract.assert_state(modal, opened, "open", false)
  end
end
