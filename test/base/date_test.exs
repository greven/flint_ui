defmodule FlintUI.Base.DateTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.date value={~D[2024-06-15]} />
      """
    end

    def short(assigns) do
      ~H"""
      <.date value={~D[2024-06-15]} format="short" />
      """
    end

    def long(assigns) do
      ~H"""
      <.date value={~D[2024-06-15]} format="long" />
      """
    end

    def with_locale(assigns) do
      ~H"""
      <.date value={~D[2024-06-15]} locale="fr" class="text-sm" />
      """
    end

    def datetime(assigns) do
      ~H"""
      <.date value={~U[2024-06-15 09:00:00Z]} />
      """
    end

    def paragraph(assigns) do
      ~H"""
      <.date value={~D[2004-09-22]} />.
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.date value={~D[2024-06-15]} id="published" data-testid="date" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a native time element with the canonical timestamp" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="date"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "datetime") == "2024-06-15"
    assert TestDOM.text(document, root) == "Jun 15, 2024"
  end

  test "renders different format styles" do
    assert TestDOM.text(render(&TestComponent.short/1), ~s([data-element="date"])) == "6/15/24"

    assert TestDOM.text(render(&TestComponent.default/1), ~s([data-element="date"])) ==
             "Jun 15, 2024"

    assert TestDOM.text(render(&TestComponent.long/1), ~s([data-element="date"])) ==
             "June 15, 2024"
  end

  test "accepts DateTime values and keeps the full timestamp" do
    document = render(&TestComponent.datetime/1)
    root = ~s([data-element="date"])

    assert TestDOM.attr(document, root, "datetime") == "2024-06-15T09:00:00Z"
    assert TestDOM.text(document, root) == "Jun 15, 2024"
  end

  test "renders the locale as lang and forwards class" do
    document = render(&TestComponent.with_locale/1)
    root = ~s([data-element="date"])

    assert TestDOM.attr(document, root, "lang") == "fr"
    assert TestDOM.attr(document, root, "class") == "text-sm"
  end

  test "does not add whitespace around the text when followed by punctuation" do
    html = render_component(&TestComponent.paragraph/1, %{})
    document = TestDOM.parse(html)

    assert TestDOM.text(document, ~s([data-element="date"])) == "Sep 22, 2004"
    assert html |> LazyHTML.from_fragment() |> LazyHTML.text() |> String.trim() == "Sep 22, 2004."
  end

  test "every rendered part attribute is declared in the schema" do
    # The root renders the caller's `class` prop (empty when unset).
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.short/1, ["class"]},
      {&TestComponent.long/1, ["class"]},
      {&TestComponent.with_locale/1, ["class"]},
      {&TestComponent.datetime/1, ["class"]},
      {&TestComponent.paragraph/1, ["class"]},
      {&TestComponent.with_rest/1, ["class", "id", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Date, document, ignore: ignore)
    end
  end
end
