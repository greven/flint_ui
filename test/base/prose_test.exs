defmodule FlintUI.Base.ProseTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.prose>
        <h2 id="install">Installation</h2>
        <p>Add the dependency.</p>
        <ul>
          <li>Add FlintUI</li>
          <li>Import the theme</li>
        </ul>
      </.prose>
      """
    end

    def article(assigns) do
      ~H"""
      <.prose
        as="article"
        id="guide"
        class="custom"
        aria-labelledby="install"
        data-prose-ignore
      >
        <h2 id="install">Installation</h2>
        <p>Content</p>
      </.prose>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a div root with semantic content by default" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="prose"])

    assert LazyHTML.tag(TestDOM.query(document, root)) == ["div"]
    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.count(document, "#{root} h2#install") == 1
    assert TestDOM.count(document, "#{root} ul li") == 2
    assert TestDOM.text(document, root) =~ "Add the dependency."
  end

  test "renders the chosen element and forwards global attributes" do
    document = render(&TestComponent.article/1)
    root = ~s([data-element="prose"])

    assert LazyHTML.tag(TestDOM.query(document, root)) == ["article"]
    assert TestDOM.attr(document, root, "id") == "guide"
    assert TestDOM.attr(document, root, "class") == "custom"
    assert TestDOM.attr(document, root, "aria-labelledby") == "install"
    assert TestDOM.attr(document, root, "data-prose-ignore") == ""
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.article/1, ["id", "class", "aria-labelledby", "data-prose-ignore"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Prose, document, ignore: ignore)
    end
  end
end
