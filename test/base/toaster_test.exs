defmodule FlintUI.Base.ToasterTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def flash(assigns) do
      assigns =
        assign(assigns, :flash, %{"info" => "Saved", "error" => "Failed", "email" => "a@b.c"})

      ~H"""
      <.toaster id="notices" flash={@flash} />
      """
    end

    def custom_keys(assigns) do
      assigns = assign(assigns, :flash, %{"info" => "Saved", "success" => "Done"})

      ~H"""
      <.toaster id="notices" flash={@flash} flash_keys={[:success]} />
      """
    end

    def slot(assigns) do
      ~H"""
      <.toaster id="notices">
        <.toast id="custom" intent="success" on_dismiss="dismiss_custom">Custom</.toast>
      </.toaster>
      """
    end

    def configured(assigns) do
      ~H"""
      <.toaster
        id="notices"
        position="bottom-start"
        max={2}
        pause_on_hover={false}
        stack={false}
      />
      """
    end

    def with_template(assigns) do
      ~H"""
      <.toaster id="notices">
        <:template id="copied">
          <.toast id="copied" intent="success" duration={1_500}>Copied</.toast>
        </:template>
      </.toaster>
      """
    end

    def with_actions(assigns) do
      payload =
        JSON.encode!(%{
          "v" => 1,
          "id" => "deleted",
          "seq" => 1,
          "intent" => "info",
          "message" => "Item deleted",
          "actions" => [
            %{"label" => "Undo", "event" => "undo_delete", "position" => "inline"},
            %{"label" => "Details", "href" => "/items/1"}
          ]
        })

      assigns = assign(assigns, :flash, %{"flint_toast:deleted" => payload})

      ~H"""
      <.toaster id="notices" flash={@flash} />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the toaster root with hook and region role" do
    document = render(&TestComponent.flash/1)
    root = ~s([data-element="toaster"])

    assert TestDOM.attr(document, root, "id") == "notices"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Toaster"
    assert TestDOM.attr(document, root, "role") == "region"
    assert TestDOM.attr(document, root, "aria-label") == "Notifications"
    assert TestDOM.attr(document, root, "data-position") == "top-end"
    assert TestDOM.attr(document, root, "data-stack") == ""
  end

  test "renders ordinary flash keys as toasts and ignores others" do
    document = render(&TestComponent.flash/1)
    toasts = TestDOM.query(document, ~s([data-element="toast"]))

    assert Enum.count(toasts) == 2

    assert TestDOM.attrs(document, ~s([data-element="toast"]), "data-flash-key") == [
             "info",
             "error"
           ]

    assert TestDOM.attrs(document, ~s([data-element="toast"]), "data-intent") == [
             "info",
             "danger"
           ]

    assert TestDOM.text(document, ~s([data-element="toaster"])) =~ "Saved"
    assert TestDOM.text(document, ~s([data-element="toaster"])) =~ "Failed"
    refute TestDOM.text(document, ~s([data-element="toaster"])) =~ "a@b.c"
  end

  test "flash_keys selects which ordinary keys to render" do
    document = render(&TestComponent.custom_keys/1)

    assert TestDOM.count(document, ~s([data-element="toast"])) == 1
    assert TestDOM.attr(document, ~s([data-element="toast"]), "data-flash-key") == "success"
  end

  test "the default slot renders hand-written toasts" do
    document = render(&TestComponent.slot/1)

    assert TestDOM.count(document, ~s([data-element="toast"])) == 1
    assert TestDOM.attr(document, ~s([data-element="toast"]), "id") == "custom"

    assert TestDOM.attr(document, ~s([data-element="toast"]), "data-on-dismiss") ==
             "dismiss_custom"
  end

  test "maps position, max, pause_on_hover, and stack to data hooks" do
    document = render(&TestComponent.configured/1)
    root = ~s([data-element="toaster"])

    assert TestDOM.attr(document, root, "data-position") == "bottom-start"
    assert TestDOM.attr(document, root, "data-max") == "2"
    assert TestDOM.attr(document, root, "data-pause-on-hover") == nil
    assert TestDOM.attr(document, root, "data-stack") == nil
  end

  test "renders templates as inert blueprints and a client-toasts region" do
    document = render(&TestComponent.with_template/1)

    assert TestDOM.count(document, ~s([data-part="client-toasts"][phx-update="ignore"])) == 1
    assert TestDOM.count(document, ~s(template[data-toast-template="copied"])) == 1
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.flash/1, []},
      {&TestComponent.custom_keys/1, []},
      {&TestComponent.slot/1, []},
      {&TestComponent.configured/1, []},
      {&TestComponent.with_template/1, []},
      {&TestComponent.with_actions/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Toaster, document, ignore: ignore)
    end
  end
end
