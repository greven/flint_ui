defmodule FlintUI.Styled.DataListTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:data_list, ~S'''
      def defaults(assigns) do
        ~H"""
        <.data_list>
          <FlintUI.Base.data_list_item>
            <FlintUI.Base.data_list_item_label>Name</FlintUI.Base.data_list_item_label>
            <FlintUI.Base.data_list_item_value>John Doe</FlintUI.Base.data_list_item_value>
          </FlintUI.Base.data_list_item>
        </.data_list>
        """
      end

      def configured(assigns) do
        ~H"""
        <.data_list
          size="sm"
          orientation="horizontal"
          divided
          align="center"
          gap="lg"
          justify="between"
          class="custom"
          data-testid="facts"
        >
          <FlintUI.Base.data_list_item>
            <FlintUI.Base.data_list_item_label>Role</FlintUI.Base.data_list_item_label>
            <FlintUI.Base.data_list_item_value>Engineer</FlintUI.Base.data_list_item_value>
          </FlintUI.Base.data_list_item>
        </.data_list>
        """
      end

      def divided(assigns) do
        ~H"""
        <.data_list divided>
          <FlintUI.Base.data_list_item>
            <FlintUI.Base.data_list_item_label>Role</FlintUI.Base.data_list_item_label>
            <FlintUI.Base.data_list_item_value>Engineer</FlintUI.Base.data_list_item_value>
          </FlintUI.Base.data_list_item>
        </.data_list>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and defaults", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :data_list, "data-data_list") == [""]
    assert attr(document, :data_list, "data-size") == ["md"]
    assert attr(document, :data_list, "data-orientation") == ["vertical"]
    assert attr(document, :data_list, "data-divided") == []
    assert attr(document, :data_list, "data-align") == ["start"]
    assert attr(document, :data_list, "data-gap") == ["sm"]
    assert attr(document, :data_list, "data-justify") == ["start"]
  end

  test "forwards size, orientation, layout props, class, and rest attributes", %{
    wrapper: wrapper
  } do
    document = render(wrapper, :configured)

    assert attr(document, :data_list, "data-size") == ["sm"]
    assert attr(document, :data_list, "data-orientation") == ["horizontal"]
    assert attr(document, :data_list, "data-divided") == []
    assert attr(document, :data_list, "data-align") == ["center"]
    assert attr(document, :data_list, "data-gap") == ["lg"]
    assert attr(document, :data_list, "data-justify") == ["between"]
    assert attr(document, :data_list, "class") == ["custom"]
    assert attr(document, :data_list, "data-testid") == ["facts"]
  end

  test "forwards divided on a vertical list", %{wrapper: wrapper} do
    document = render(wrapper, :divided)

    assert attr(document, :data_list, "data-orientation") == ["vertical"]
    assert attr(document, :data_list, "data-divided") == [""]
  end
end
