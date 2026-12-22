defmodule FlintUI.Styled.PopoverTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:popover, ~S'''
      def defaults(assigns) do
        ~H"""
        <.popover id="pop" aria_label="Account">
          <button>Open</button>
          <:content>Account settings</:content>
        </.popover>
        """
      end

      def configured(assigns) do
        ~H"""
        <.popover
          id="pop"
          opened
          placement="top"
          align="start"
          arrow
          class="extra"
        >
          <button class="trigger-extra">Open</button>
          <:content>
            <strong>Rich</strong> content
          </:content>
        </.popover>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "adds the data-popover marker and default hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :popover, "data-popover") == [""]
    assert attr(document, :popover, "data-element") == ["popover"]
    assert attr(document, :popover, "data-state") == ["closed"]
    assert attr(document, :popover, "data-placement") == ["bottom"]
    assert attr(document, :popover, "data-align") == ["center"]
  end

  test "forwards positioning and state props", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    assert attr(document, :popover, "data-state") == ["open"]
    assert attr(document, :popover, "data-placement") == ["top"]
    assert attr(document, :popover, "data-align") == ["start"]
    assert attr(document, :popover, "class") == ["extra"]
  end

  test "renders the trigger and dialog content", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.query(document, ~s([data-element="popover"] > button)) |> LazyHTML.text() ==
             "Open"

    assert part_attr(document, "content", "role") == ["dialog"]
    assert part_attr(document, "content", "aria-label") == ["Account"]
  end

  test "renders the arrow only when asked", %{wrapper: wrapper} do
    assert count_part(render(wrapper, :defaults), "arrow") == 0
    assert count_part(render(wrapper, :configured), "arrow") == 1
  end
end
