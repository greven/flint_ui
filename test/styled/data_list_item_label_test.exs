defmodule FlintUI.Styled.DataListItemLabelTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:data_list_item_label, ~S'''
      def defaults(assigns) do
        ~H"""
        <.data_list_item_label class="custom" data-testid="label">Email</.data_list_item_label>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and forwards class and rest attributes", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :data_list_item_label, "data-data_list_item_label") == [""]
    assert attr(document, :data_list_item_label, "data-part") == ["label"]
    assert attr(document, :data_list_item_label, "class") == ["custom"]
    assert attr(document, :data_list_item_label, "data-testid") == ["label"]
  end
end
