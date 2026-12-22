defmodule FlintUI.Styled.ListTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:list, ~S'''
      def details(assigns) do
        ~H"""
        <.list class="extra" data-role="test">
          <:item title="Title">The Pragmatic Programmer</:item>
          <:item title="Views">42</:item>
        </.list>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders a styled list with item rows", %{wrapper: wrapper} do
    document = render(wrapper, :details)

    assert LazyHTML.tag(root(document, :list)) == ["ul"]
    assert attr(document, :list, "data-list") == [""]
    assert attr(document, :list, "class") == ["extra"]
    assert attr(document, :list, "data-role") == ["test"]

    rows = root(document, :list) |> LazyHTML.query(~s([data-element="item"]))
    assert Enum.count(rows) == 2
    assert Enum.all?(rows, &(LazyHTML.tag(&1) == ["li"]))
    assert LazyHTML.text(root(document, :list)) =~ "The Pragmatic Programmer"
    assert LazyHTML.text(root(document, :list)) =~ "42"
  end
end
