defmodule FlintUI.Styled.IntersectTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:intersect, ~S'''
      def defaults(assigns) do
        ~H"""
        <.intersect id="observer">
          <span data-testid="content">Observed</span>
        </.intersect>
        """
      end

      def composing(assigns) do
        ~H"""
        <.intersect
          id="observer"
          as="li"
          threshold="0 0.5 1"
          root="timeline"
          root_margin="400px 0px"
          once
          intersect_event="item_seen"
          class="custom"
          data-role="test"
        >
          <span data-testid="content">Observed</span>
        </.intersect>
        """
      end

      def disabled(assigns) do
        ~H"""
        <.intersect id="observer" disabled>No hook</.intersect>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the marker and the default observed element", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :intersect)) == ["div"]
    assert attr(document, :intersect, "data-intersect") == [""]
    assert attr(document, :intersect, "data-element") == ["intersect"]
    assert attr(document, :intersect, "data-part") == ["root"]
    assert attr(document, :intersect, "id") == ["observer"]
    assert attr(document, :intersect, "phx-hook") == ["FlintUI.Intersect"]
    assert attr(document, :intersect, "data-threshold") == ["0"]

    assert LazyHTML.text(root(document, :intersect)) |> String.trim() == "Observed"
  end

  test "forwards the observation options, class, and global attributes", %{wrapper: wrapper} do
    document = render(wrapper, :composing)

    assert LazyHTML.tag(root(document, :intersect)) == ["li"]
    assert attr(document, :intersect, "data-threshold") == ["0 0.5 1"]
    assert attr(document, :intersect, "data-root") == ["timeline"]
    assert attr(document, :intersect, "data-root-margin") == ["400px 0px"]
    assert attr(document, :intersect, "data-once") == [""]
    assert attr(document, :intersect, "data-intersect-event") == ["item_seen"]
    assert attr(document, :intersect, "class") == ["custom"]
    assert attr(document, :intersect, "data-role") == ["test"]
  end

  test "disabled forwards the state without the hook", %{wrapper: wrapper} do
    document = render(wrapper, :disabled)

    assert attr(document, :intersect, "data-disabled") == [""]
    assert attr(document, :intersect, "phx-hook") == []
  end
end
