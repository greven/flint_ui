defmodule FlintUI.Styled.CopyButtonTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:copy_button, ~S'''
      def defaults(assigns) do
        ~H"""
        <.copy_button from="install-command" />
        """
      end

      def configured(assigns) do
        ~H"""
        <.copy_button
          value="mix flint.add copy_button"
          from="install-command"
          label="Copy install command"
          success_label="Command copied"
          variant="outline"
          color="primary"
          size="lg"
          disabled
          class="extra"
        >
          Copy
        </.copy_button>
        """
      end

      def text_only(assigns) do
        ~H"""
        <.copy_button from="install-command" text="Copy token" />
        """
      end

      def custom_icons(assigns) do
        ~H"""
        <.copy_button
          from="install-command"
          icon="lucide-clipboard"
          success_icon="lucide-thumbs-up"
          error_icon="lucide-thumbs-down"
        />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the defaults onto the data hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :copy_button)) == ["button"]
    assert attr(document, :copy_button, "type") == ["button"]
    assert attr(document, :copy_button, "data-copy_button") == [""]
    assert attr(document, :copy_button, "data-variant") == ["ghost"]
    assert attr(document, :copy_button, "data-color") == ["neutral"]
    assert attr(document, :copy_button, "data-size") == ["sm"]
    assert attr(document, :copy_button, "data-copy-from") == ["install-command"]
    assert attr(document, :copy_button, "aria-label") == ["Copy"]
  end

  test "maps configured props and forwards the base contract", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    assert attr(document, :copy_button, "data-copy-value") == ["mix flint.add copy_button"]
    assert attr(document, :copy_button, "data-copy-from") == ["install-command"]
    assert attr(document, :copy_button, "aria-label") == ["Copy install command"]
    assert attr(document, :copy_button, "data-copy-success-label") == ["Command copied"]
    assert attr(document, :copy_button, "data-variant") == ["outline"]
    assert attr(document, :copy_button, "data-color") == ["primary"]
    assert attr(document, :copy_button, "data-size") == ["lg"]
    assert attr(document, :copy_button, "disabled") == [""]
    assert attr(document, :copy_button, "class") == ["extra"]
    assert LazyHTML.text(part(document, "copy_state")) |> String.trim() == "Copy"
  end

  test "text becomes the accessible name", %{wrapper: wrapper} do
    document = render(wrapper, :text_only)

    assert attr(document, :copy_button, "aria-label") == ["Copy token"]
    assert LazyHTML.text(part(document, "copy_state")) |> String.trim() == "Copy token"
  end

  test "renders custom icons", %{wrapper: wrapper} do
    document = render(wrapper, :custom_icons)

    assert Enum.count(LazyHTML.query(document, ".lucide-clipboard")) == 1
    assert Enum.count(LazyHTML.query(document, ".lucide-thumbs-up")) == 1
    assert Enum.count(LazyHTML.query(document, ".lucide-thumbs-down")) == 1
  end
end
