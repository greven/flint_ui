defmodule FlintUI.Styled.ImageTest do
  use FlintUI.StyledCase, async: true

  alias FlintUI.TestDOM

  setup_all do
    wrapper =
      compile_wrapper!(:image, ~S'''
      def defaults(assigns) do
        ~H"""
        <.image src="https://example.com/photo.jpg" alt="A mountain lake" width={800} height={600} />
        """
      end

      def fitted(assigns) do
        ~H"""
        <.image
          src="https://example.com/photo.jpg"
          alt="A mountain lake"
          width={800}
          height={600}
          fit="contain"
          radius="lg"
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

      def with_sources_and_fallback(assigns) do
        ~H"""
        <.image src="https://example.com/photo.jpg" alt="A mountain lake" width={800} height={600}>
          <:source type="image/avif" srcset="https://example.com/photo.avif" />
          <:source type="image/webp" srcset="https://example.com/photo.webp" sizes="100vw" />
          <:fallback><span data-test="fallback">Image unavailable</span></:fallback>
        </.image>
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
          class="fl-w-full"
        />
        """
      end

      def string_dimensions(assigns) do
        ~H"""
        <.image src="https://example.com/photo.jpg" alt="A mountain lake" width="1280" height="720" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the default hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :image, "data-image") == [""]
    assert attr(document, :image, "data-fit") == ["cover"]
    assert attr(document, :image, "data-radius") == ["none"]
    assert attr(document, :image, "data-status") == ["loading"]

    image = part(document, "image")
    assert LazyHTML.attribute(image, "src") == ["https://example.com/photo.jpg"]
    assert LazyHTML.attribute(image, "alt") == ["A mountain lake"]
    assert LazyHTML.attribute(image, "width") == ["800"]
    assert LazyHTML.attribute(image, "height") == ["600"]
  end

  test "maps fit and radius onto their hooks", %{wrapper: wrapper} do
    document = render(wrapper, :fitted)

    assert attr(document, :image, "data-fit") == ["contain"]
    assert attr(document, :image, "data-radius") == ["lg"]
  end

  test "renders the placeholder with the reserved box", %{wrapper: wrapper} do
    document = render(wrapper, :with_placeholder)

    placeholder = part(document, "placeholder")
    assert LazyHTML.attribute(placeholder, "src") == ["https://example.com/photo-blur.jpg"]
    assert LazyHTML.attribute(placeholder, "width") == ["800"]
    assert LazyHTML.attribute(placeholder, "height") == ["600"]
    assert LazyHTML.attribute(placeholder, "aria-hidden") == ["true"]
  end

  test "forwards source slots and the fallback slot", %{wrapper: wrapper} do
    document = render(wrapper, :with_sources_and_fallback)

    assert TestDOM.count(document, "picture") == 1
    assert TestDOM.count(document, ~s(picture [data-part="image"])) == 1

    assert TestDOM.attr(document, ~s(source[type="image/avif"]), "srcset") ==
             "https://example.com/photo.avif"

    assert TestDOM.attr(document, ~s(source[type="image/webp"]), "sizes") == "100vw"

    fallback = part(document, "fallback")
    assert LazyHTML.attribute(fallback, "hidden") == [""]
    assert TestDOM.count(document, ~s([data-test="fallback"])) == 1
  end

  test "forwards rest attributes to the image and class to the root", %{wrapper: wrapper} do
    document = render(wrapper, :with_rest)

    assert TestDOM.attr(document, ~s([data-part="image"]), "loading") == "lazy"
    assert attr(document, :image, "class") == ["fl-w-full"]
  end

  test "accepts digit-string dimensions like the HTML attributes", %{wrapper: wrapper} do
    document = render(wrapper, :string_dimensions)

    image = part(document, "image")
    assert LazyHTML.attribute(image, "width") == ["1280"]
    assert LazyHTML.attribute(image, "height") == ["720"]
  end
end
