defmodule FlintUI.Base.AccordionTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.accordion id="faq">
        <p>Items</p>
      </.accordion>
      """
    end

    def configured(assigns) do
      ~H"""
      <.accordion id="faq" multiple require_open disabled>
        <p>Items</p>
      </.accordion>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the root with the accordion identity and hook" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="accordion"])

    assert TestDOM.attr(document, root, "id") == "faq"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.Accordion"
    assert TestDOM.attr(document, root, "data-part") == "root"
  end

  test "renders the inner block" do
    document = render(&TestComponent.default/1)

    assert TestDOM.text(document, ~s([data-element="accordion"])) == "Items"
  end

  test "flags multiple, require_open, and disabled as presence hooks" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="accordion"])

    assert TestDOM.attr(document, root, "data-multiple") == nil
    assert TestDOM.attr(document, root, "data-require-open") == nil
    assert TestDOM.attr(document, root, "data-disabled") == nil

    document = render(&TestComponent.configured/1)

    assert TestDOM.attr(document, root, "data-multiple") == ""
    assert TestDOM.attr(document, root, "data-require-open") == ""
    assert TestDOM.attr(document, root, "data-disabled") == ""
  end
end
