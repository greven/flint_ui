defmodule FlintUI.Base.ItemTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.item>
        <:title>Profile</:title>
        <:description>Name and email.</:description>
      </.item>
      """
    end

    def full(assigns) do
      ~H"""
      <.item id="member">
        <:media><span data-test="avatar">CP</span></:media>
        <:title>José Valim</:title>
        <:description>valim@elixir.com</:description>
        <span data-test="body">Owner</span>
        <:actions><button type="button">Edit</button></:actions>
        <:footer>Joined 2024</:footer>
      </.item>
      """
    end

    def linked(assigns) do
      ~H"""
      <.item href="/settings/profile">
        <:title>Profile</:title>
      </.item>
      """
    end

    def as_li(assigns) do
      ~H"""
      <.item as="li">
        <:title>Profile</:title>
      </.item>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="item"])

  test "renders a plain row with the item hooks and content" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, @selector) == 1
    assert TestDOM.attr(document, @selector, "data-part") == "root"
    assert TestDOM.attr(document, @selector, "data-link") == nil

    assert TestDOM.text(document, ~s([data-part="title"])) == "Profile"
    assert TestDOM.text(document, ~s([data-part="description"])) == "Name and email."
  end

  test "renders every optional region" do
    document = render(&TestComponent.full/1)

    assert TestDOM.attr(document, @selector, "id") == "member"
    assert TestDOM.text(document, ~s([data-part="media"])) =~ "CP"
    assert TestDOM.text(document, ~s([data-part="title"])) == "José Valim"
    assert TestDOM.text(document, ~s([data-part="description"])) == "valim@elixir.com"
    assert TestDOM.text(document, ~s([data-part="body"])) =~ "Owner"
    assert TestDOM.text(document, ~s([data-part="footer"])) == "Joined 2024"
    assert TestDOM.count(document, ~s([data-part="actions"] button)) == 1
  end

  test "omits empty regions" do
    document = render(&TestComponent.default/1)

    assert TestDOM.empty?(document, ~s([data-part="media"]))
    assert TestDOM.empty?(document, ~s([data-part="body"]))
    assert TestDOM.empty?(document, ~s([data-part="actions"]))
    assert TestDOM.empty?(document, ~s([data-part="footer"]))
  end

  test "renders the root as a link when href is set" do
    document = render(&TestComponent.linked/1)

    root = TestDOM.query(document, @selector)
    assert LazyHTML.tag(root) == ["a"]
    assert TestDOM.attr(document, @selector, "href") == "/settings/profile"
    assert TestDOM.attr(document, @selector, "data-link") == ""
  end

  test "can render a list item" do
    document = render(&TestComponent.as_li/1)

    root = TestDOM.query(document, @selector)
    assert LazyHTML.tag(root) == ["li"]
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.full/1, ["id"]},
      {&TestComponent.linked/1, ["href"]},
      {&TestComponent.as_li/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Item, document, ignore: ignore)
    end
  end
end
