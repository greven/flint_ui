defmodule FlintUI.Base.AvatarTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def with_class(assigns) do
      ~H"""
      <.avatar alt="Jane Doe" class="ring-2" />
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

  test "every rendered part attribute is declared in the schema" do
    # class and style are styling pass-throughs; the inline attributes render
    # even when empty, so every scenario ignores them
    scenarios = [
      {&TestComponent.with_image/1, ["class", "style", "loading"]},
      {&TestComponent.no_src/1, ["class", "style"]},
      {&TestComponent.text_fallback/1, ["class", "style"]},
      {&TestComponent.custom_fallback/1, ["class", "style"]},
      {&TestComponent.decorative/1, ["class", "style"]},
      {&TestComponent.with_class/1, ["class", "style"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Avatar, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    avatar = FlintUI.Base.Avatar

    with_image = render(&TestComponent.with_image/1)
    PartsContract.assert_state(avatar, with_image, "loading")

    for name <- ~w(loaded error fallback) do
      PartsContract.assert_state(avatar, with_image, name, false)
    end

    no_src = render(&TestComponent.no_src/1)
    PartsContract.assert_state(avatar, no_src, "fallback")

    for name <- ~w(loading loaded error) do
      PartsContract.assert_state(avatar, no_src, name, false)
    end

    # loaded and error are set by the bundled script, never server-rendered
    decorative = render(&TestComponent.decorative/1)
    PartsContract.assert_state(avatar, decorative, "fallback")
    PartsContract.assert_state(avatar, decorative, "loading", false)
  end
end
