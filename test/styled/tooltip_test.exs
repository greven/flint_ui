defmodule FlintUI.Styled.TooltipTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:tooltip, ~S'''
      def defaults(assigns) do
        ~H"""
        <.tooltip id="tip" text="Save changes">
          <button>Save</button>
        </.tooltip>
        """
      end

      def configured(assigns) do
        ~H"""
        <.tooltip
          id="tip"
          placement="bottom"
          align="start"
          offset={12}
          delay={0}
          arrow
          disabled
        >
          <button>Help</button>
          <:content>
            <strong>Rich</strong> hint
          </:content>
        </.tooltip>
        """
      end

      def generated(assigns) do
        ~H"""
        <.tooltip text="Save changes">
          <button>Save</button>
        </.tooltip>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default positioning props onto the data hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :tooltip, "data-tooltip") == [""]
    assert attr(document, :tooltip, "data-state") == ["closed"]
    assert attr(document, :tooltip, "data-placement") == ["top"]
    assert attr(document, :tooltip, "data-align") == ["center"]
    assert attr(document, :tooltip, "data-offset") == ["4"]
  end

  test "forwards configured positioning and disabled state", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    assert attr(document, :tooltip, "data-placement") == ["bottom"]
    assert attr(document, :tooltip, "data-align") == ["start"]
    assert attr(document, :tooltip, "data-offset") == ["12"]
    assert attr(document, :tooltip, "data-delay") == ["0"]
    assert attr(document, :tooltip, "data-disabled") == [""]
  end

  test "renders the default slot as the trigger and wires the content", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.query(document, ~s([data-element="tooltip"] > button)) |> LazyHTML.text() ==
             "Save"

    assert part_attr(document, "content", "role") == ["tooltip"]
    assert part_attr(document, "content", "popover") == ["manual"]
    assert part_attr(document, "content", "id") == ["tip-content"]
    assert part(document, "content") |> LazyHTML.text() |> String.trim() == "Save changes"
  end

  test "renders rich content from the :content slot", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    content = part(document, "content")
    assert LazyHTML.text(content) |> String.trim() == "Rich hint"
    assert LazyHTML.query(content, "strong") |> LazyHTML.text() == "Rich"
  end

  test "generates an id when none is given", %{wrapper: wrapper} do
    document = render(wrapper, :generated)

    [root_id] = attr(document, :tooltip, "id")

    assert root_id =~ ~r/^fl-tooltip-/
    assert part_attr(document, "content", "id") == ["#{root_id}-content"]
  end

  test "omits the arrow by default and renders it when enabled", %{wrapper: wrapper} do
    assert count_part(render(wrapper, :defaults), "arrow") == 0
    assert count_part(render(wrapper, :configured), "arrow") == 1
  end
end
