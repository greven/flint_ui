defmodule FlintUI.Base.TextTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.text id="intro" class="base-class">Body copy</.text>
      """
    end

    def inline(assigns) do
      ~H"""
      <.text as="span">Inline text</.text>
      """
    end

    def link(assigns) do
      ~H"""
      <.text href="/pricing" class="link-class">View pricing</.text>
      """
    end

    def with_trailing(assigns) do
      ~H"""
      <.text href="/docs">
        Read the docs
        <:trailing><span data-test="arrow">→</span></:trailing>
      </.text>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a paragraph by default with the text hooks" do
    document = render(&TestComponent.default/1)
    root = TestDOM.element(document, "text")

    assert LazyHTML.tag(root) == ["p"]
    assert TestDOM.attr(document, ~s([data-element="text"]), "data-part") == "root"
    assert TestDOM.attr(document, ~s([data-element="text"]), "id") == "intro"
    assert TestDOM.attr(document, ~s([data-element="text"]), "class") == "base-class"
    assert TestDOM.text(document, ~s([data-element="text"])) == "Body copy"
  end

  test "renders the element chosen by as" do
    document = render(&TestComponent.inline/1)

    assert LazyHTML.tag(TestDOM.element(document, "text")) == ["span"]
    assert TestDOM.text(document, ~s([data-element="text"])) == "Inline text"
  end

  test "renders a native link when href is given" do
    document = render(&TestComponent.link/1)
    root = TestDOM.element(document, "text")

    assert LazyHTML.tag(root) == ["a"]
    assert TestDOM.attr(document, ~s([data-element="text"]), "href") == "/pricing"
    assert TestDOM.attr(document, ~s([data-element="text"]), "class") == "link-class"
    assert TestDOM.text(document, ~s([data-element="text"])) == "View pricing"
  end

  test "renders the trailing slot inside the same element" do
    document = render(&TestComponent.with_trailing/1)

    assert LazyHTML.tag(TestDOM.element(document, "text")) == ["a"]
    assert TestDOM.count(document, ~s([data-part="trailing"])) == 1
    assert TestDOM.count(document, ~s([data-part="trailing"] [data-test="arrow"])) == 1
    assert TestDOM.text(document, ~s([data-element="text"])) =~ "Read the docs"
  end

  test "every rendered part attribute is declared in the schema" do
    # Caller globals (`id`, `class`) pass through :rest; `href` is declared.
    scenarios = [
      {&TestComponent.default/1, ["id", "class"]},
      {&TestComponent.inline/1, []},
      {&TestComponent.link/1, ["class"]},
      {&TestComponent.with_trailing/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Text, document, ignore: ignore)
    end
  end
end
