defmodule FlintUI.Base.RelativeTimeTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.relative_time at={~U[2024-06-15 09:00:00Z]} now={~U[2024-06-15 12:00:00Z]} />
      """
    end

    def with_format(assigns) do
      ~H"""
      <.relative_time
        at={~U[2024-06-15 09:00:00Z]}
        now={~U[2024-06-15 12:00:00Z]}
        format="short"
      />
      """
    end

    def with_numeric(assigns) do
      ~H"""
      <.relative_time
        at={~U[2024-06-14 12:00:00Z]}
        now={~U[2024-06-15 12:00:00Z]}
        numeric="always"
      />
      """
    end

    def future(assigns) do
      ~H"""
      <.relative_time at={~U[2024-06-18 12:00:00Z]} now={~U[2024-06-15 12:00:00Z]} />
      """
    end

    def with_locale(assigns) do
      ~H"""
      <.relative_time
        at={~U[2024-06-15 09:00:00Z]}
        now={~U[2024-06-15 12:00:00Z]}
        locale="fr"
        class="text-sm"
      />
      """
    end

    def paragraph(assigns) do
      ~H"""
      <.relative_time at={~U[2004-09-22 08:00:00Z]} now={~U[2004-10-08 08:00:00Z]} />.
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a native time element with the canonical timestamp and phrase" do
    document = render(&TestComponent.default/1)
    root = TestDOM.element(document, "relative_time")

    assert LazyHTML.tag(root) == ["time"]
    assert TestDOM.attr(document, ~s([data-element="relative_time"]), "data-part") == "root"

    assert TestDOM.attr(document, ~s([data-element="relative_time"]), "datetime") ==
             "2024-06-15T09:00:00Z"

    assert TestDOM.text(document, ~s([data-element="relative_time"])) == "3 hours ago"
  end

  test "renders past and future phrases" do
    assert render(&TestComponent.default/1) |> TestDOM.text(~s([data-element="relative_time"])) ==
             "3 hours ago"

    assert render(&TestComponent.future/1) |> TestDOM.text(~s([data-element="relative_time"])) ==
             "in 3 days"
  end

  test "supports short and narrow format styles" do
    assert render(&TestComponent.with_format/1)
           |> TestDOM.text(~s([data-element="relative_time"])) == "3 hr. ago"
  end

  test "numeric always renders a number instead of named forms" do
    assert render(&TestComponent.with_numeric/1)
           |> TestDOM.text(~s([data-element="relative_time"])) == "1 day ago"
  end

  test "renders locale as lang and forwards global attributes" do
    document = render(&TestComponent.with_locale/1)
    root = ~s([data-element="relative_time"])

    assert TestDOM.attr(document, root, "lang") == "fr"
    assert TestDOM.attr(document, root, "class") == "text-sm"
  end

  test "does not add whitespace around the phrase when followed by punctuation" do
    html = render_component(&TestComponent.paragraph/1, %{})
    document = TestDOM.parse(html)

    assert TestDOM.text(document, ~s([data-element="relative_time"])) == "2 weeks ago"
    assert html |> LazyHTML.from_fragment() |> LazyHTML.text() |> String.trim() == "2 weeks ago."
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.with_format/1, ["class"]},
      {&TestComponent.with_numeric/1, ["class"]},
      {&TestComponent.future/1, ["class"]},
      {&TestComponent.with_locale/1, ["class"]},
      {&TestComponent.paragraph/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.RelativeTime, document, ignore: ignore)
    end
  end
end
