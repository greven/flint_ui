defmodule FlintUI.Styled.ItemGroupTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:item_group, ~S'''
      def defaults(assigns) do
        ~H"""
        <.item_group class="extra" data-role="test">
          <div data-test="row">Profile</div>
          <div data-test="row">Security</div>
        </.item_group>
        """
      end

      def attached(assigns) do
        ~H"""
        <.item_group attached label="Account settings">
          <div data-test="row">Profile</div>
          <div data-test="row">Security</div>
        </.item_group>
        """
      end

      def striped(assigns) do
        ~H"""
        <.item_group striped gap="lg">
          <div data-test="row">Profile</div>
          <div data-test="row">Security</div>
        </.item_group>
        """
      end

      def semantic_list(assigns) do
        ~H"""
        <.item_group as="ul" aria-label="Settings">
          <li>Profile</li>
        </.item_group>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the group hooks and children", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :item_group)) == ["div"]
    assert attr(document, :item_group, "data-item_group") == [""]
    assert attr(document, :item_group, "data-gap") == ["md"]
    assert attr(document, :item_group, "data-attached") == []
    assert attr(document, :item_group, "data-striped") == []
    assert attr(document, :item_group, "class") == ["extra"]
    assert attr(document, :item_group, "data-role") == ["test"]

    assert root(document, :item_group) |> LazyHTML.query(~s([data-test="row"])) |> Enum.count() ==
             2
  end

  test "maps the attached treatment", %{wrapper: wrapper} do
    document = render(wrapper, :attached)

    assert attr(document, :item_group, "data-attached") == [""]
    assert attr(document, :item_group, "role") == ["group"]
    assert attr(document, :item_group, "aria-label") == ["Account settings"]
  end

  test "maps the striped and gap treatments", %{wrapper: wrapper} do
    document = render(wrapper, :striped)

    assert attr(document, :item_group, "data-striped") == [""]
    assert attr(document, :item_group, "data-gap") == ["lg"]
    assert attr(document, :item_group, "data-attached") == []
  end

  test "forwards the root element for a semantic list", %{wrapper: wrapper} do
    document = render(wrapper, :semantic_list)

    assert LazyHTML.tag(root(document, :item_group)) == ["ul"]
    assert attr(document, :item_group, "aria-label") == ["Settings"]
    assert root(document, :item_group) |> LazyHTML.query("li") |> Enum.count() == 1
  end
end
