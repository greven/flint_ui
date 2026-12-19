defmodule FlintUI.Styled.DataListItemValueTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:data_list_item_value, ~S'''
      def defaults(assigns) do
        ~H"""
        <.data_list_item_value class="custom" data-testid="value">john@example.com</.data_list_item_value>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and forwards class and rest attributes", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :data_list_item_value, "data-data_list_item_value") == [""]
    assert attr(document, :data_list_item_value, "data-part") == ["value"]
    assert attr(document, :data_list_item_value, "class") == ["custom"]
    assert attr(document, :data_list_item_value, "data-testid") == ["value"]
  end
end
