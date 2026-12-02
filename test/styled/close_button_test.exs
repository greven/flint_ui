defmodule FlintUI.Styled.CloseButtonTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:close_button, ~S'''
      def defaults(assigns) do
        ~H"""
        <.close_button />
        """
      end

      def labelled(assigns) do
        ~H"""
        <.close_button label="Close settings" size="lg" id="dismiss" phx-click="close" />
        """
      end

      def custom_icon(assigns) do
        ~H"""
        <.close_button icon="lucide-circle-x" />
        """
      end

      def custom_content(assigns) do
        ~H"""
        <.close_button label="Dismiss">
          <span id="custom-close">x</span>
        </.close_button>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the quiet xs control with the default icon", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :close_button)) == ["button"]
    assert attr(document, :close_button, "type") == ["button"]
    assert attr(document, :close_button, "data-close_button") == [""]
    assert attr(document, :close_button, "data-size") == ["xs"]
    assert attr(document, :close_button, "aria-label") == ["Close"]

    icon = LazyHTML.query(root(document, :close_button), ~s([data-element="icon"]))
    assert LazyHTML.attribute(icon, "class") == ["lucide-x"]
  end

  test "maps size, label, and forwarded attributes", %{wrapper: wrapper} do
    document = render(wrapper, :labelled)

    assert attr(document, :close_button, "data-size") == ["lg"]
    assert attr(document, :close_button, "aria-label") == ["Close settings"]
    assert attr(document, :close_button, "id") == ["dismiss"]
    assert attr(document, :close_button, "phx-click") == ["close"]
  end

  test "maps a custom icon", %{wrapper: wrapper} do
    document = render(wrapper, :custom_icon)

    icon = LazyHTML.query(root(document, :close_button), ~s([data-element="icon"]))
    assert LazyHTML.attribute(icon, "class") == ["lucide-circle-x"]
  end

  test "keeps the slot content instead of the default icon", %{wrapper: wrapper} do
    document = render(wrapper, :custom_content)

    assert LazyHTML.query(root(document, :close_button), "#custom-close") != []

    assert LazyHTML.query(root(document, :close_button), ~s([data-element="icon"]))
           |> LazyHTML.to_html() == ""

    assert LazyHTML.query(root(document, :close_button), ~s([data-part="close-icon"]))
           |> LazyHTML.to_html() == ""
  end
end
