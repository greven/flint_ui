defmodule FlintUI.Styled.LoadingTextTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:loading_text, ~S'''
      def defaults(assigns) do
        ~H"""
        <.loading_text text="Saving" />
        """
      end

      def custom_dots(assigns) do
        ~H"""
        <.loading_text text="Syncing" dots={5} />
        """
      end

      def configured(assigns) do
        ~H"""
        <.loading_text
          text="Syncing"
          variant="shimmer"
          color="success"
          class="extra"
          data-role="test"
        />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp text_part(document) do
    document |> part("text") |> LazyHTML.text() |> String.trim()
  end

  test "maps the defaults and renders the copy with its dots", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :loading_text)) == ["span"]
    assert attr(document, :loading_text, "data-loading_text") == [""]
    assert attr(document, :loading_text, "data-variant") == ["dots"]
    assert attr(document, :loading_text, "data-color") == []
    assert text_part(document) == "Saving"
    assert count_part(document, "dot") == 3
  end

  test "forwards the dot count", %{wrapper: wrapper} do
    document = render(wrapper, :custom_dots)

    assert text_part(document) == "Syncing"
    assert count_part(document, "dot") == 5
  end

  test "maps the variant, color, and global attributes", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    assert attr(document, :loading_text, "data-variant") == ["shimmer"]
    assert attr(document, :loading_text, "data-color") == ["success"]
    assert attr(document, :loading_text, "class") == ["extra"]
    assert attr(document, :loading_text, "data-role") == ["test"]
  end
end
