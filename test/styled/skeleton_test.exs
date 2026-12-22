defmodule FlintUI.Styled.SkeletonTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:skeleton, ~S'''
      def defaults(assigns) do
        ~H"""
        <.skeleton />
        """
      end

      def styled(assigns) do
        ~H"""
        <.skeleton
          animation="shimmer"
          id="loading"
          class="fl-size-xl fl-rounded-full"
        />
        """
      end

      def hatched(assigns) do
        ~H"""
        <.skeleton pattern="hatched" animation="none" />
        """
      end

      def element(assigns) do
        ~H"""
        <.skeleton as="span" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the default styled hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :skeleton)) == ["div"]
    assert attr(document, :skeleton, "data-skeleton") == [""]
    assert attr(document, :skeleton, "data-pattern") == ["solid"]
    assert attr(document, :skeleton, "data-animation") == ["pulse"]
    assert attr(document, :skeleton, "aria-hidden") == ["true"]
  end

  test "maps animation and forwards class and id", %{wrapper: wrapper} do
    document = render(wrapper, :styled)

    assert attr(document, :skeleton, "data-animation") == ["shimmer"]
    assert attr(document, :skeleton, "class") == ["fl-size-xl fl-rounded-full"]
    assert attr(document, :skeleton, "id") == ["loading"]
  end

  test "renders the hatched pattern", %{wrapper: wrapper} do
    document = render(wrapper, :hatched)

    assert attr(document, :skeleton, "data-pattern") == ["hatched"]
    assert attr(document, :skeleton, "data-animation") == ["none"]
  end

  test "forwards the root element via as", %{wrapper: wrapper} do
    document = render(wrapper, :element)

    assert LazyHTML.tag(root(document, :skeleton)) == ["span"]
  end
end
