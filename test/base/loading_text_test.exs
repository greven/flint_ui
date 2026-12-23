defmodule FlintUI.Base.LoadingTextTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.loading_text text="Loading" />
      """
    end

    def dots(assigns) do
      ~H"""
      <.loading_text text="Syncing" variant="dots" dots={5} />
      """
    end

    def blink(assigns) do
      ~H"""
      <.loading_text text="Thinking" variant="blink" />
      """
    end

    def wave(assigns) do
      ~H"""
      <.loading_text text="Ab c" variant="wave" />
      """
    end

    def shimmer(assigns) do
      ~H"""
      <.loading_text text="Generating" variant="shimmer" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a span root with the copy and the dots variant by default" do
    document = render(&TestComponent.default/1)
    root = ~s([data-element="loading_text"])

    assert TestDOM.attr(document, root, "data-part") == "root"
    assert TestDOM.attr(document, root, "data-variant") == "dots"
    assert TestDOM.attr(document, root, "data-loading-indicator") == ""
    assert TestDOM.text(document, ~s([data-part="text"])) == "Loading"
  end

  test "dots variant appends decorative dots hidden from assistive technology" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, ~s([data-part="dot"])) == 3
    assert TestDOM.attr(document, ~s([data-part="dots"]), "aria-hidden") == "true"
  end

  test "the dot count is configurable" do
    document = render(&TestComponent.dots/1)

    assert TestDOM.count(document, ~s([data-part="dot"])) == 5
  end

  test "blink variant pulses the text and renders no dots" do
    document = render(&TestComponent.blink/1)

    assert TestDOM.attr(document, ~s([data-element="loading_text"]), "data-variant") == "blink"
    assert TestDOM.count(document, ~s([data-part="text"])) == 1
    assert TestDOM.empty?(document, ~s([data-part="dot"]))
  end

  test "wave variant splits the copy into graphemes" do
    document = render(&TestComponent.wave/1)

    assert TestDOM.attr(document, ~s([data-element="loading_text"]), "data-variant") == "wave"
    assert TestDOM.count(document, ~s([data-part="char"])) == 4
    assert TestDOM.text(document, ~s([data-part="text"])) == "Ab c"
    assert TestDOM.empty?(document, ~s([data-part="dot"]))
  end

  test "every rendered part attribute is declared in the schema" do
    # `class` mirrors the public prop; HEEx renders it even when empty.
    scenarios = [
      {&TestComponent.default/1, ["class"]},
      {&TestComponent.dots/1, ["class"]},
      {&TestComponent.blink/1, ["class"]},
      {&TestComponent.wave/1, ["class"]},
      {&TestComponent.shimmer/1, ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.LoadingText, document, ignore: ignore)
    end
  end
end
