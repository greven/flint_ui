defmodule FlintUI.Styled.TimelineItemTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:timeline_item, ~S'''
      def defaults(assigns) do
        ~H"""
        <.timeline_item>
          <:title>Project kickoff</:title>
          <:description>Set the milestones.</:description>
        </.timeline_item>
        """
      end

      def with_state(assigns) do
        ~H"""
        <.timeline_item state="completed">
          <:opposite><time>Mar 15</time></:opposite>
          <:title>Project kickoff</:title>
        </.timeline_item>
        """
      end

      def with_icon(assigns) do
        ~H"""
        <.timeline_item icon="lucide-check">
          <:title>Done</:title>
        </.timeline_item>
        """
      end

      def with_marker_slot(assigns) do
        ~H"""
        <.timeline_item icon="lucide-check">
          <:marker><span data-test="custom-marker">M</span></:marker>
          <:title>Done</:title>
        </.timeline_item>
        """
      end

      def with_datetime(assigns) do
        ~H"""
        <.timeline_item datetime="2025-03-15">
          <:time>Mar 15</:time>
          <:title>Event</:title>
        </.timeline_item>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default parts", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :timeline_item, "data-timeline_item") == [""]
    assert attr(document, :timeline_item, "data-element") == ["timeline_item"]
    assert attr(document, :timeline_item, "data-state") == []
    assert count_part(document, "marker") == 1
    assert count_part(document, "connector") == 2
    assert count_part(document, "title") == 1
    assert count_part(document, "description") == 1
  end

  test "maps state onto the root hook", %{wrapper: wrapper} do
    document = render(wrapper, :with_state)

    assert attr(document, :timeline_item, "data-state") == ["completed"]
    assert count_part(document, "opposite") == 1
  end

  test "renders an icon in the marker when no custom marker slot is given", %{wrapper: wrapper} do
    document = render(wrapper, :with_icon)

    assert count_part(document, "marker") == 1
    assert part_attr(document, "marker", "data-filled") == [""]
    assert part_attr(document, "marker", "aria-hidden") == []
  end

  test "prefers the marker slot over the icon prop", %{wrapper: wrapper} do
    document = render(wrapper, :with_marker_slot)

    assert FlintUI.TestDOM.count(document, ~s([data-test="custom-marker"])) == 1
    assert part_attr(document, "marker", "data-filled") == [""]
  end

  test "renders the time slot inside a time element when datetime is set", %{wrapper: wrapper} do
    document = render(wrapper, :with_datetime)

    assert part_attr(document, "time", "datetime") == ["2025-03-15"]
    assert LazyHTML.tag(part(document, "time")) == ["time"]
  end
end
