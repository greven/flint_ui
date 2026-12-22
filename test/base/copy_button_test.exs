defmodule FlintUI.Base.CopyButtonTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.copy_button value="hello">Copy</.copy_button>
      """
    end

    def with_value(assigns) do
      ~H"""
      <.copy_button value="mix flint.add copy_button">Copy</.copy_button>
      """
    end

    def with_from(assigns) do
      ~H"""
      <.copy_button from="install-command" attribute="data-command">Copy</.copy_button>
      """
    end

    def with_states(assigns) do
      ~H"""
      <.copy_button value="hello">
        Copy
        <:success><span data-test="success">Copied!</span></:success>
        <:error><span data-test="error">Failed!</span></:error>
      </.copy_button>
      """
    end

    def disabled(assigns) do
      ~H"""
      <.copy_button value="hello" disabled>Copy</.copy_button>
      """
    end

    def custom_labels(assigns) do
      ~H"""
      <.copy_button
        value="hello"
        label="Copy install command"
        success_label="Link copied"
        error_label="Try again"
        feedback_duration={800}
      >
        Copy
      </.copy_button>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a native button that never submits" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="copy_button"])

    assert TestDOM.count(document, ~s(button[data-element="copy_button"])) == 1
    assert TestDOM.attr(document, root, "type") == "button"
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-copy") == ""
  end

  test "carries the default feedback contract" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="copy_button"])

    assert TestDOM.attr(document, root, "aria-label") == "Copy"
    assert TestDOM.attr(document, root, "data-copy-duration") == "2000"
    assert TestDOM.attr(document, root, "data-copy-success-label") == "Copied"
    assert TestDOM.attr(document, root, "data-copy-error-label") == "Copy failed"
  end

  test "renders a literal value source" do
    document = render(&TestComponent.with_value/1)
    root = ~s([data-element="copy_button"])

    assert TestDOM.attr(document, root, "data-copy-value") == "mix flint.add copy_button"
    assert TestDOM.empty?(document, ~s(#{root}[data-copy-from]))
  end

  test "renders the target id and optional attribute" do
    document = render(&TestComponent.with_from/1)
    root = ~s([data-element="copy_button"])

    assert TestDOM.attr(document, root, "data-copy-from") == "install-command"
    assert TestDOM.attr(document, root, "data-copy-attribute") == "data-command"
  end

  test "renders success and error state content as decorative" do
    document = render(&TestComponent.with_states/1)

    assert TestDOM.count(document, ~s([data-part="states"])) == 1
    assert TestDOM.text(document, ~s([data-part="copy_state"])) == "Copy"
    assert TestDOM.attr(document, ~s([data-part="success_state"]), "aria-hidden") == "true"
    assert TestDOM.attr(document, ~s([data-part="error_state"]), "aria-hidden") == "true"
    assert TestDOM.text(document, ~s([data-part="success_state"])) == "Copied!"
    assert TestDOM.text(document, ~s([data-part="error_state"])) == "Failed!"
  end

  test "omits state parts when their slots are not given" do
    document = render(&TestComponent.default/1)

    assert TestDOM.empty?(document, ~s([data-part="success_state"]))
    assert TestDOM.empty?(document, ~s([data-part="error_state"]))
  end

  test "disabled disables the native button and marks the visual state" do
    document = render(&TestComponent.disabled/1)
    root = ~s([data-element="copy_button"])

    assert TestDOM.attr(document, root, "disabled") == ""
    assert TestDOM.attr(document, root, "data-disabled") == ""
  end

  test "uses the configured labels and duration" do
    document = render(&TestComponent.custom_labels/1)
    root = ~s([data-element="copy_button"])

    assert TestDOM.attr(document, root, "aria-label") == "Copy install command"
    assert TestDOM.attr(document, root, "data-copy-success-label") == "Link copied"
    assert TestDOM.attr(document, root, "data-copy-error-label") == "Try again"
    assert TestDOM.attr(document, root, "data-copy-duration") == "800"
  end
end
