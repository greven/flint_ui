defmodule FlintUI.Base.ScrollAreaTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  defmodule TestComponent do
    use FlintUI

    def scroll_area_example(assigns) do
      assigns =
        assigns
        |> assign_new(:orientation, fn -> "vertical" end)
        |> assign_new(:visibility, fn -> "hover" end)
        |> assign_new(:scroll_hide_delay, fn -> 800 end)
        |> assign_new(:aria_label, fn -> nil end)
        |> assign_new(:focusable, fn -> true end)
        |> assign_new(:stick_to_end, fn -> false end)

      ~H"""
      <.scroll_area
        id="test"
        orientation={@orientation}
        visibility={@visibility}
        scroll_hide_delay={@scroll_hide_delay}
        aria_label={@aria_label}
        focusable={@focusable}
        stick_to_end={@stick_to_end}
      >
        <p>Content</p>
      </.scroll_area>
      """
    end
  end

  defp render(assigns \\ []) do
    render_component(&TestComponent.scroll_area_example/1, assigns)
    |> LazyHTML.from_fragment()
  end

  defp part(html, name), do: LazyHTML.query(html, ~s([data-part="#{name}"]))

  defp attr(html, selector, name) do
    html |> LazyHTML.query(selector) |> LazyHTML.attribute(name)
  end

  test "renders the root and hook" do
    root = part(render(), "root")

    assert LazyHTML.attribute(root, "id") == ["test"]
    assert LazyHTML.attribute(root, "phx-hook") == ["FlintUI.ScrollArea"]
    assert LazyHTML.attribute(root, "data-element") == ["scroll_area"]
    assert LazyHTML.attribute(root, "data-part") == ["root"]
    assert LazyHTML.attribute(root, "data-orientation") == ["vertical"]
    assert LazyHTML.attribute(root, "data-visibility") == ["hover"]
    assert LazyHTML.attribute(root, "data-scroll-hide-delay") == ["800"]
    assert LazyHTML.attribute(root, "data-stick-to-end") == []
  end

  test "renders the viewport, content, and decorative bars in order" do
    html = render()

    assert LazyHTML.attribute(part(html, "viewport"), "tabindex") == ["0"]
    assert LazyHTML.attribute(part(html, "viewport"), "role") == []
    assert LazyHTML.attribute(part(html, "content"), "data-part") == ["content"]

    scrollbars = LazyHTML.query(html, ~s([data-part="scrollbar"]))
    assert LazyHTML.to_html(scrollbars) != ""

    vertical = LazyHTML.query(html, ~s([data-part="scrollbar"][data-orientation="vertical"]))
    horizontal = LazyHTML.query(html, ~s([data-part="scrollbar"][data-orientation="horizontal"]))
    assert LazyHTML.attribute(vertical, "aria-hidden") == ["true"]
    assert LazyHTML.attribute(horizontal, "aria-hidden") == ["true"]

    thumbs = LazyHTML.query(html, ~s([data-part="thumb"]))
    assert LazyHTML.to_html(thumbs) != ""
    assert LazyHTML.attribute(part(html, "corner"), "aria-hidden") == ["true"]
  end

  test "exposes the accessible region only when labelled" do
    plain = render()
    assert attr(plain, ~s([data-part="viewport"]), "role") == []
    assert attr(plain, ~s([data-part="viewport"]), "aria-label") == []

    labelled = render(aria_label: "Activity")
    assert attr(labelled, ~s([data-part="viewport"]), "role") == ["region"]
    assert attr(labelled, ~s([data-part="viewport"]), "aria-label") == ["Activity"]
  end

  test "can opt out of the keyboard tab stop" do
    html = render(focusable: false)
    assert attr(html, ~s([data-part="viewport"]), "tabindex") == []
  end

  test "maps orientation, visibility, delay, and stick-to-end" do
    html =
      render(
        orientation: "both",
        visibility: "native",
        scroll_hide_delay: 250,
        stick_to_end: true
      )

    root = part(html, "root")
    assert LazyHTML.attribute(root, "data-orientation") == ["both"]
    assert LazyHTML.attribute(root, "data-visibility") == ["native"]
    assert LazyHTML.attribute(root, "data-scroll-hide-delay") == ["250"]
    assert LazyHTML.attribute(root, "data-stick-to-end") == [""]
  end

  test "renders slot content inside the content part" do
    html = render()
    content = part(html, "content")

    assert content |> LazyHTML.text() |> String.trim() == "Content"
  end

  test "exposes metadata" do
    meta = FlintUI.Base.ScrollArea.meta()

    assert meta.name == :scroll_area
    assert meta.type == :layout
    assert meta.since == "0.1"
    assert meta.status == :draft
  end

  test "scroll_to builds a JS command" do
    assert %Phoenix.LiveView.JS{} = FlintUI.Base.ScrollArea.scroll_to("test", :bottom)
    assert %Phoenix.LiveView.JS{} = FlintUI.Base.ScrollArea.scroll_to("test", {0, 120})
    assert %Phoenix.LiveView.JS{} = FlintUI.scroll_to("test", :top, behavior: :auto)
  end
end
