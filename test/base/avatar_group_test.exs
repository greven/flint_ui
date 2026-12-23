defmodule FlintUI.Base.AvatarGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def plain(assigns) do
      ~H"""
      <.avatar_group>
        <.avatar alt="Jane Doe" />
        <.avatar alt="John Smith" />
      </.avatar_group>
      """
    end

    def labelled(assigns) do
      ~H"""
      <.avatar_group label="Project members" as="div">
        <.avatar alt="Jane Doe" />
      </.avatar_group>
      """
    end

    def role_wins(assigns) do
      ~H"""
      <.avatar_group label="Project members" role="list">
        <.avatar alt="Jane Doe" />
      </.avatar_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a plain span container with both avatars" do
    document = render(&TestComponent.plain/1)
    root = ~s([data-element="avatar_group"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.empty?(document, ~s(#{root}[role]))
    assert TestDOM.count(document, ~s([data-element="avatar"])) == 2
  end

  test "a label exposes a named group and as chooses the root element" do
    document = render(&TestComponent.labelled/1)
    root = ~s([data-element="avatar_group"])

    assert TestDOM.attr(document, root, "role") == "group"
    assert TestDOM.attr(document, root, "aria-label") == "Project members"
  end

  test "an explicit role wins over the labelled default" do
    document = render(&TestComponent.role_wins/1)
    root = ~s([data-element="avatar_group"])

    assert TestDOM.attr(document, root, "role") == "list"
    assert TestDOM.attr(document, root, "aria-label") == "Project members"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.plain/1, []},
      {&TestComponent.labelled/1, []},
      {&TestComponent.role_wins/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.AvatarGroup, document, ignore: ignore)
    end
  end
end
