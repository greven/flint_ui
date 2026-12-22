defmodule FlintUI.Styled.TimelineTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    module = Module.concat([FlintUITest, Styled, Timeline])

    Code.compile_string(~s'''
    defmodule #{inspect(module)} do
      use Phoenix.Component

      #{FlintUI.Generator.component_source(:timeline)}
      #{FlintUI.Generator.component_source(:timeline_item)}

      def defaults(assigns) do
        ~H"""
        <.timeline>
          <.timeline_item state="completed">
            <:opposite><time datetime="2025-03-15">Mar 15</time></:opposite>
            <:title>Project kickoff</:title>
          </.timeline_item>
          <.timeline_item state="current" icon="lucide-palette">
            <:title>Design phase</:title>
          </.timeline_item>
          <.timeline_item>
            <:title>Development sprint</:title>
          </.timeline_item>
        </.timeline>
        """
      end

      def custom(assigns) do
        ~H"""
        <.timeline
          orientation="horizontal"
          size="lg"
          color="info"
          marker_placement="alternate"
          marker_alignment="center"
          connector_gap="md"
          label="Release history"
        >
          <.timeline_item icon="lucide-rocket">
            <:title>Kickoff</:title>
          </.timeline_item>
          <.timeline_item>
            <:marker><span data-test="marker">Avatar</span></:marker>
            <:title>Launch</:title>
          </.timeline_item>
        </.timeline>
        """
      end
    end
    ''')

    %{wrapper: module}
  end

  test "maps the default props onto the data hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :timeline, "data-timeline") == [""]
    assert attr(document, :timeline, "data-size") == ["md"]
    assert attr(document, :timeline, "data-color") == ["primary"]
    assert attr(document, :timeline, "data-orientation") == ["vertical"]
    assert attr(document, :timeline, "data-marker-placement") == ["start"]
    assert attr(document, :timeline, "data-marker-alignment") == ["start"]
    assert attr(document, :timeline, "data-connector-gap") == ["none"]
    assert LazyHTML.tag(root(document, :timeline)) == ["ol"]
  end

  test "maps item state and renders opposite and title slots", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)
    items = LazyHTML.query(document, ~s([data-element="timeline_item"]))

    assert Enum.count(items) == 3
    assert LazyHTML.attribute(Enum.at(items, 0), "data-state") == ["completed"]
    assert LazyHTML.attribute(Enum.at(items, 1), "data-state") == ["current"]
    assert LazyHTML.attribute(Enum.at(items, 2), "data-state") == []

    first = Enum.at(items, 0)
    opposite = LazyHTML.query(first, ~s([data-part="opposite"]))
    title = LazyHTML.query(first, ~s([data-part="title"]))

    assert LazyHTML.query(opposite, "time") |> LazyHTML.attribute("datetime") == ["2025-03-15"]
    assert LazyHTML.text(title) |> String.trim() == "Project kickoff"
  end

  test "renders the icon shortcut in the marker", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)
    items = LazyHTML.query(document, ~s([data-element="timeline_item"]))
    second = Enum.at(items, 1)

    assert LazyHTML.query(second, "[data-part='marker'] [data-element='icon'].lucide-palette") !=
             []

    assert LazyHTML.attribute(LazyHTML.query(second, "[data-part='marker']"), "data-filled") == [
             ""
           ]
  end

  test "maps custom props and lets a custom marker win over the icon", %{wrapper: wrapper} do
    document = render(wrapper, :custom)

    assert attr(document, :timeline, "data-size") == ["lg"]
    assert attr(document, :timeline, "data-color") == ["info"]
    assert attr(document, :timeline, "data-orientation") == ["horizontal"]
    assert attr(document, :timeline, "data-marker-placement") == ["alternate"]
    assert attr(document, :timeline, "data-marker-alignment") == ["center"]
    assert attr(document, :timeline, "data-connector-gap") == ["md"]
    assert attr(document, :timeline, "aria-label") == ["Release history"]

    marker = part(document, "marker")
    assert LazyHTML.query(marker, "[data-test='marker']") |> LazyHTML.text() == "Avatar"
  end
end
