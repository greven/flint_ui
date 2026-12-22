defmodule FlintUI.Styled.AvatarTest do
  use FlintUI.StyledCase, async: true

  alias FlintUI.TestDOM

  setup_all do
    wrapper =
      compile_wrapper!(:avatar, ~S'''
      def defaults(assigns) do
        ~H"""
        <.avatar src="https://example.com/jane.jpg" alt="Jane Doe" />
        """
      end

      def numeric_size(assigns) do
        ~H"""
        <.avatar alt="Jane Doe" size={40} />
        """
      end

      def square(assigns) do
        ~H"""
        <.avatar alt="Jane Doe" shape="square" radius="lg" color="primary" />
        """
      end

      def nameless(assigns) do
        ~H"""
        <.avatar />
        """
      end

      def custom_fallback(assigns) do
        ~H"""
        <.avatar alt="Jane Doe">
          <:fallback><span id="custom">Custom</span></:fallback>
        </.avatar>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp fallback(document), do: LazyHTML.query(document, ~s([data-part="fallback"]))
  defp image(document), do: LazyHTML.query(document, ~s([data-part="image"]))

  test "renders the default hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :avatar, "data-avatar") == [""]
    assert attr(document, :avatar, "data-size") == ["md"]
    assert attr(document, :avatar, "data-radius") == ["none"]
    assert attr(document, :avatar, "data-shape") == ["circle"]
    assert attr(document, :avatar, "data-color") == ["neutral"]
    assert LazyHTML.attribute(image(document), "src") == ["https://example.com/jane.jpg"]
    assert LazyHTML.attribute(image(document), "alt") == ["Jane Doe"]
    assert LazyHTML.text(fallback(document)) |> String.trim() == "JD"
  end

  test "converts a numeric size from pixels to rem", %{wrapper: wrapper} do
    document = render(wrapper, :numeric_size)

    assert attr(document, :avatar, "data-size") == []

    assert TestDOM.style_var(document, ~s([data-element="avatar"]), "--fl-avatar-size") ==
             "2.5rem"
  end

  test "maps shape, radius, and color", %{wrapper: wrapper} do
    document = render(wrapper, :square)

    assert attr(document, :avatar, "data-shape") == ["square"]
    assert attr(document, :avatar, "data-radius") == ["lg"]
    assert attr(document, :avatar, "data-color") == ["primary"]
  end

  test "renders the user icon when no alt or text is available", %{wrapper: wrapper} do
    document = render(wrapper, :nameless)

    assert LazyHTML.attribute(fallback(document), "data-fallback") == ["slot"]

    assert LazyHTML.attribute(LazyHTML.query(document, ~s([data-element="icon"])), "class") ==
             ["fl-icon-user"]
  end

  test "a custom fallback slot wins over the default icon", %{wrapper: wrapper} do
    document = render(wrapper, :custom_fallback)

    assert document |> LazyHTML.query(~s(#custom)) |> LazyHTML.text() == "Custom"
    assert document |> LazyHTML.query(~s([data-element="icon"])) |> LazyHTML.to_html() == ""
  end
end
