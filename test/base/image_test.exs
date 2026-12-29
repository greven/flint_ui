defmodule FlintUI.Base.ImageTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def basic(assigns) do
      ~H"""
      <.image src="https://example.com/photo.jpg" alt="A mountain lake" width={800} height={600} />
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.image
        src="https://example.com/photo.jpg"
        alt="A mountain lake"
        width={800}
        height={600}
        loading="lazy"
        decoding="async"
      />
      """
    end

    def with_placeholder(assigns) do
      ~H"""
      <.image
        src="https://example.com/photo.jpg"
        alt="A mountain lake"
        width={800}
        height={600}
        placeholder_src="https://example.com/photo-blur.jpg"
      />
      """
    end

    def with_sources(assigns) do
      ~H"""
      <.image src="https://example.com/photo.jpg" alt="A mountain lake" width={800} height={600}>
        <:source type="image/avif" srcset="https://example.com/photo.avif" />
        <:source type="image/webp" srcset="https://example.com/photo.webp" sizes="100vw" />
      </.image>
      """
    end

    def with_fallback(assigns) do
      ~H"""
      <.image src="https://example.com/photo.jpg" alt="A mountain lake" width={800} height={600}>
        <:fallback><span data-test="fallback">Image unavailable</span></:fallback>
      </.image>
      """
    end

    def decorative(assigns) do
      ~H"""
      <.image src="https://example.com/photo.jpg" alt="" width={800} height={600} />
      """
    end

    def with_class(assigns) do
      ~H"""
      <.image
        src="https://example.com/photo.jpg"
        alt="A mountain lake"
        width={800}
        height={600}
        class="rounded"
      />
      """
    end

    def string_dimensions(assigns) do
      ~H"""
      <.image src="https://example.com/photo.jpg" alt="A mountain lake" width="1280" height="720" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders the image with its attributes and loading status" do
    document = render(&TestComponent.basic/1)
    root = ~s([data-element="image"])
    image = ~s([data-part="image"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-status") == "loading"
    assert TestDOM.attr(document, image, "src") == "https://example.com/photo.jpg"
    assert TestDOM.attr(document, image, "alt") == "A mountain lake"
    assert TestDOM.attr(document, image, "width") == "800"
    assert TestDOM.attr(document, image, "height") == "600"
    assert TestDOM.empty?(document, ~s([data-part="placeholder"]))
    assert TestDOM.empty?(document, ~s([data-part="fallback"]))
    assert TestDOM.empty?(document, "picture")
  end

  test "forwards rest attributes to the image" do
    document = render(&TestComponent.with_rest/1)
    image = ~s([data-part="image"])

    assert TestDOM.attr(document, image, "loading") == "lazy"
    assert TestDOM.attr(document, image, "decoding") == "async"
  end

  test "renders a decorative placeholder behind the image" do
    document = render(&TestComponent.with_placeholder/1)
    placeholder = ~s([data-part="placeholder"])

    assert TestDOM.attr(document, placeholder, "src") == "https://example.com/photo-blur.jpg"
    assert TestDOM.attr(document, placeholder, "alt") == ""
    assert TestDOM.attr(document, placeholder, "aria-hidden") == "true"
    assert TestDOM.attr(document, placeholder, "width") == "800"
    assert TestDOM.attr(document, placeholder, "height") == "600"
    assert TestDOM.attr(document, placeholder, "hidden") == nil
  end

  test "wraps the image in a picture when sources are given" do
    document = render(&TestComponent.with_sources/1)

    assert TestDOM.count(document, "picture") == 1
    assert TestDOM.count(document, ~s(picture [data-part="image"])) == 1

    sources = TestDOM.query(document, "picture source")
    assert Enum.count(sources) == 2

    assert TestDOM.attr(document, ~s(source[type="image/avif"]), "srcset") ==
             "https://example.com/photo.avif"

    assert TestDOM.attr(document, ~s(source[type="image/webp"]), "srcset") ==
             "https://example.com/photo.webp"

    assert TestDOM.attr(document, ~s(source[type="image/webp"]), "sizes") == "100vw"
  end

  test "renders the fallback hidden until the bundled script reveals it" do
    document = render(&TestComponent.with_fallback/1)
    fallback = ~s([data-part="fallback"])

    assert TestDOM.attr(document, fallback, "hidden") == ""
    assert TestDOM.count(document, ~s([data-test="fallback"])) == 1
    assert TestDOM.text(document, fallback) == "Image unavailable"
  end

  test "an empty alt renders a decorative image" do
    document = render(&TestComponent.decorative/1)

    assert TestDOM.attr(document, ~s([data-part="image"]), "alt") == ""
  end

  test "class applies to the root" do
    document = render(&TestComponent.with_class/1)

    assert TestDOM.attr(document, ~s([data-element="image"]), "class") == "rounded"
  end

  test "accepts digit-string dimensions like the HTML attributes" do
    document = render(&TestComponent.string_dimensions/1)
    image = ~s([data-part="image"])

    assert TestDOM.attr(document, image, "width") == "1280"
    assert TestDOM.attr(document, image, "height") == "720"
  end

  test "every rendered part attribute is declared in the schema" do
    # class and style are styling pass-throughs; rest attributes (loading,
    # decoding) are caller globals, not part of the component's metadata
    scenarios = [
      {&TestComponent.basic/1, ["class", "style"]},
      {&TestComponent.with_rest/1, ["class", "style", "loading", "decoding"]},
      {&TestComponent.with_placeholder/1, ["class", "style"]},
      {&TestComponent.with_sources/1, ["class", "style"]},
      {&TestComponent.with_fallback/1, ["class", "style"]},
      {&TestComponent.decorative/1, ["class", "style"]},
      {&TestComponent.with_class/1, ["class", "style"]},
      {&TestComponent.string_dimensions/1, ["class", "style"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Image, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    image = FlintUI.Base.Image

    for fun <- [
          &TestComponent.basic/1,
          &TestComponent.with_placeholder/1,
          &TestComponent.with_sources/1,
          &TestComponent.with_fallback/1,
          &TestComponent.decorative/1
        ] do
      document = render(fun)
      PartsContract.assert_state(image, document, "loading")

      # loaded and error are set by the bundled script, never server-rendered
      for name <- ~w(loaded error) do
        PartsContract.assert_state(image, document, name, false)
      end
    end
  end
end
