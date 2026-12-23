defmodule FlintUI.Styled.DataListItemTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:data_list_item, ~S'''
      def defaults(assigns) do
        ~H"""
        <.data_list_item class="custom" data-testid="row">
          <FlintUI.Base.data_list_item_label>Name</FlintUI.Base.data_list_item_label>
          <FlintUI.Base.data_list_item_value>John Doe</FlintUI.Base.data_list_item_value>
        </.data_list_item>
        """
      end

      def vertical(assigns) do
        ~H"""
        <.data_list_item orientation="vertical">
          <FlintUI.Base.data_list_item_label>Name</FlintUI.Base.data_list_item_label>
          <FlintUI.Base.data_list_item_value>John Doe</FlintUI.Base.data_list_item_value>
        </.data_list_item>
        """
      end

      def label_end(assigns) do
        ~H"""
        <.data_list_item label_position="end">
          <FlintUI.Base.data_list_item_label>Name</FlintUI.Base.data_list_item_label>
          <FlintUI.Base.data_list_item_value>John Doe</FlintUI.Base.data_list_item_value>
        </.data_list_item>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and forwards class and rest attributes", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :data_list_item, "data-data_list_item") == [""]
    assert attr(document, :data_list_item, "data-part") == ["root"]
    assert attr(document, :data_list_item, "data-orientation") == ["horizontal"]
    assert attr(document, :data_list_item, "class") == ["custom"]
    assert attr(document, :data_list_item, "data-testid") == ["row"]
  end

  test "forwards orientation to the item", %{wrapper: wrapper} do
    document = render(wrapper, :vertical)

    assert attr(document, :data_list_item, "data-orientation") == ["vertical"]
  end

  test "forwards label_position to the item", %{wrapper: wrapper} do
    document = render(wrapper, :label_end)

    assert attr(document, :data_list_item, "data-label-position") == ["end"]
  end
end
