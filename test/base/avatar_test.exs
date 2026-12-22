defmodule FlintUI.Base.AvatarTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def with_image(assigns) do
      ~H"""
      <.avatar src="https://example.com/jane.jpg" alt="Jane Doe" loading="lazy" width="80" />
      """
    end

    def no_src(assigns) do
      ~H"""
      <.avatar alt="Cher" />
      """
    end

    def text_fallback(assigns) do
      ~H"""
      <.avatar alt="Jane Doe" text="+3" />
      """
    end

    def custom_fallback(assigns) do
      ~H"""
      <.avatar alt="Jane Doe">
        <:fallback><span data-test="custom">X</span></:fallback>
      </.avatar>
      """
    end

    def decorative(assigns) do
      ~H"""
      <.avatar alt="" text="JD" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the image with its attributes and loading status" do
    document = render(&TestComponent.with_image/1)
    root = ~s([data-element="avatar"])
    image = ~s([data-part="image"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-status") == "loading"
    assert TestDOM.attr(document, image, "src") == "https://example.com/jane.jpg"
    assert TestDOM.attr(document, image, "alt") == "Jane Doe"
    assert TestDOM.attr(document, image, "loading") == "lazy"
    assert TestDOM.attr(document, image, "width") == "80"
  end

  test "renders initials as fallback when src is absent" do
    document = render(&TestComponent.no_src/1)
    root = ~s([data-element="avatar"])
    fallback = ~s([data-part="fallback"])

    assert TestDOM.attr(document, root, "data-status") == "fallback"
    assert TestDOM.empty?(document, ~s([data-part="image"]))
    assert TestDOM.attr(document, fallback, "data-fallback") == "initials"
    assert TestDOM.attr(document, fallback, "role") == "img"
    assert TestDOM.attr(document, fallback, "aria-label") == "Cher"
    assert TestDOM.text(document, fallback) == "C"
  end

  test "renders fixed text instead of initials" do
    document = render(&TestComponent.text_fallback/1)
    fallback = ~s([data-part="fallback"])

    assert TestDOM.attr(document, fallback, "data-fallback") == "text"
    assert TestDOM.attr(document, fallback, "aria-label") == "Jane Doe"
    assert TestDOM.text(document, fallback) == "+3"
  end

  test "a fallback slot replaces initials" do
    document = render(&TestComponent.custom_fallback/1)
    fallback = ~s([data-part="fallback"])

    assert TestDOM.attr(document, fallback, "data-fallback") == "slot"
    assert TestDOM.count(document, ~s([data-test="custom"])) == 1
    assert TestDOM.text(document, fallback) == "X"
  end

  test "an empty alt makes the fallback decorative" do
    document = render(&TestComponent.decorative/1)
    fallback = ~s([data-part="fallback"])

    assert TestDOM.attr(document, fallback, "aria-hidden") == "true"
    assert TestDOM.empty?(document, ~s(#{fallback}[role]))
    assert TestDOM.empty?(document, ~s(#{fallback}[aria-label]))
    assert TestDOM.text(document, fallback) == "JD"
  end
end
