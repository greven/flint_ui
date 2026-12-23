defmodule FlintUI.Base.ToastTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.toast id="saved" title="Changes saved">Your profile is up to date.</.toast>
      """
    end

    def danger(assigns) do
      ~H"""
      <.toast id="failed" intent="danger" title="Could not save">Try again.</.toast>
      """
    end

    def loading(assigns) do
      ~H"""
      <.toast id="export" intent="loading" progress={:indeterminate}>Exporting…</.toast>
      """
    end

    def with_progress(assigns) do
      ~H"""
      <.toast id="export" intent="loading" progress={45} title="Exporting">45 of 100 rows</.toast>
      """
    end

    def not_dismissible(assigns) do
      ~H"""
      <.toast id="locked" dismissible={false} intent="info">Working…</.toast>
      """
    end

    def with_actions(assigns) do
      ~H"""
      <.toast id="deleted" intent="info" title="Item deleted">
        You can restore it.
        <:actions><button type="button" id="undo">Undo</button></:actions>
      </.toast>
      """
    end

    def timed(assigns) do
      ~H"""
      <.toast id="timed" duration={4_000} title="Closing soon">A timed toast.</.toast>
      """
    end

    def with_dismiss_callback(assigns) do
      ~H"""
      <.toast
        id="upload"
        intent="info"
        duration={0}
        on_dismiss="dismiss_upload"
        dismiss_params={%{"source" => "upload"}}
      >
        Uploading…
      </.toast>
      """
    end

    def with_icon(assigns) do
      ~H"""
      <.toast id="iconed" intent="success" show_icon={true} title="Saved">Body</.toast>
      """
    end

    def with_icon_slot(assigns) do
      ~H"""
      <.toast id="custom-icon" intent="info">
        <:icon><span data-test="custom-icon">!</span></:icon>
        Body
      </.toast>
      """
    end

    def with_inline_actions(assigns) do
      ~H"""
      <.toast id="ack" intent="info" title="Done">
        <:inline_actions><button type="button">OK</button></:inline_actions>
        Body
      </.toast>
      """
    end

    def swipe(assigns) do
      ~H"""
      <.toast id="swipable" swipe>Body</.toast>
      """
    end

    def solid_variant(assigns) do
      ~H"""
      <.toast id="solid" intent="success" data-variant="solid">Saved</.toast>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a status region with intent, title, and body" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="toast"])

    assert TestDOM.attr(document, root, "id") == "saved"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-intent") == "neutral"
    assert TestDOM.attr(document, root, "data-color") == "neutral"
    assert TestDOM.attr(document, root, "data-state") == "open"
    assert TestDOM.attr(document, root, "role") == "status"
    assert TestDOM.attr(document, root, "aria-atomic") == "true"
    assert TestDOM.attr(document, root, "data-dismissible") == ""

    assert TestDOM.text(document, ~s([data-part="title"])) == "Changes saved"
    assert TestDOM.text(document, ~s([data-part="body"])) == "Your profile is up to date."
  end

  test "danger defaults to alert role, other intents to status" do
    assert render(&TestComponent.danger/1)
           |> then(&TestDOM.attr(&1, ~s([data-element="toast"]), "role")) == "alert"

    assert render(&TestComponent.default/1)
           |> then(&TestDOM.attr(&1, ~s([data-element="toast"]), "role")) == "status"
  end

  test "loading intent sets aria-busy and renders a progress element" do
    document = render(&TestComponent.loading/1)
    root = ~s([data-element="toast"])

    assert TestDOM.attr(document, root, "data-intent") == "loading"
    assert TestDOM.attr(document, root, "data-color") == "info"
    assert TestDOM.attr(document, root, "aria-busy") == "true"
    assert TestDOM.count(document, ~s([data-part="progress"])) == 1
  end

  test "progress renders a native progress element with value" do
    document = render(&TestComponent.with_progress/1)
    progress = ~s([data-part="progress"])

    assert TestDOM.attr(document, progress, "max") == "100"
    assert TestDOM.attr(document, progress, "value") == "45"
    assert TestDOM.attr(document, progress, "aria-label") == "Exporting"
  end

  test "a non-dismissible toast omits the close button" do
    document = render(&TestComponent.not_dismissible/1)
    root = ~s([data-element="toast"])

    assert TestDOM.attr(document, root, "data-dismissible") == nil
    assert TestDOM.empty?(document, ~s([data-part="close"]))
  end

  test "renders the actions slot below the body" do
    document = render(&TestComponent.with_actions/1)

    assert TestDOM.text(document, ~s([data-part="actions"])) == "Undo"
    assert TestDOM.count(document, ~s([data-part="actions"] #undo)) == 1
  end

  test "a timed toast renders the countdown timer band" do
    document = render(&TestComponent.timed/1)
    root = ~s([data-element="toast"])

    assert TestDOM.attr(document, root, "data-duration") == "4000"
    assert TestDOM.attr(document, root, "data-timer") == ""
    assert TestDOM.attr(document, ~s([data-part="timer"]), "aria-hidden") == "true"
    assert TestDOM.count(document, ~s([data-part="timer-fill"])) == 1
  end

  test "forwards dismissal callbacks as data attributes" do
    document = render(&TestComponent.with_dismiss_callback/1)
    root = ~s([data-element="toast"])

    assert TestDOM.attr(document, root, "data-on-dismiss") == "dismiss_upload"

    assert JSON.decode!(TestDOM.attr(document, root, "data-dismiss-params")) == %{
             "source" => "upload"
           }
  end

  test "every rendered part attribute is declared in the schema" do
    # The close control is a nested FlintUI.Base.close_button: its `type` and
    # `aria-label` (from `close_label`) are its own contract. The native
    # progress element's `max`, `value`, and `aria-label` mirror public props.
    close = ["type", "aria-label"]

    scenarios = [
      {&TestComponent.default/1, close},
      {&TestComponent.danger/1, close},
      {&TestComponent.loading/1, ["max" | close]},
      {&TestComponent.with_progress/1, ["max", "value" | close]},
      {&TestComponent.not_dismissible/1, []},
      {&TestComponent.with_actions/1, close},
      {&TestComponent.timed/1, close},
      {&TestComponent.with_dismiss_callback/1, close},
      {&TestComponent.with_icon/1, close},
      {&TestComponent.with_icon_slot/1, close},
      {&TestComponent.with_inline_actions/1, close},
      {&TestComponent.swipe/1, close},
      {&TestComponent.solid_variant/1, ["data-variant" | close]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Toast, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    toast = FlintUI.Base.Toast

    default = render(&TestComponent.default/1)
    PartsContract.assert_state(toast, default, "open")
    PartsContract.assert_state(toast, default, "closing", false)

    danger = render(&TestComponent.danger/1)
    PartsContract.assert_state(toast, danger, "open")
    PartsContract.assert_state(toast, danger, "closing", false)

    # The toaster hook owns the closing state; the server always renders open.
    timed = render(&TestComponent.timed/1)
    PartsContract.assert_state(toast, timed, "open")
    PartsContract.assert_state(toast, timed, "closing", false)
  end
end
