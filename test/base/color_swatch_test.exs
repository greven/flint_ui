defmodule FlintUI.Base.ColorSwatchTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.color_swatch />
      """
    end

    def colored(assigns) do
      ~H"""
      <.color_swatch color="#1D72FE" />
      """
    end

    def with_content(assigns) do
      ~H"""
      <.color_swatch color="var(--fl-color-pink-500)">
        <span data-test="content">Pink</span>
      </.color_swatch>
      """
    end

    def copyable(assigns) do
      ~H"""
      <.color_swatch color="#1D72FE" copy />
      """
    end

    def copyable_with_value(assigns) do
      ~H"""
      <.color_swatch color="var(--fl-color-pink-500)" copy value="#EC4899" />
      """
    end

    def copyable_with_label(assigns) do
      ~H"""
      <.color_swatch color="#1D72FE" copy label="Copy brand blue" />
      """
    end

    def copyable_with_aria_label(assigns) do
      ~H"""
      <.color_swatch color="#1D72FE" copy aria-label="Copy the accent" />
      """
    end

    def with_style(assigns) do
      ~H"""
      <.color_swatch color="#1D72FE" style="margin: 1rem" />
      """
    end
  end

  @root ~s([data-element="color_swatch"])

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  test "renders a span with the component hooks by default" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, ~s(span[data-element="color_swatch"][data-part="root"])) == 1
    assert TestDOM.empty?(document, "button")
    assert TestDOM.attrs(document, @root, "data-copy") == []
  end

  test "applies the color as an inline background and custom property" do
    document = render(&TestComponent.colored/1)

    assert TestDOM.style_var(document, @root, "--fl-color-swatch-color") == "#1D72FE"
    assert TestDOM.style_var(document, @root, "background") == "var(--fl-color-swatch-color)"
  end

  test "renders no inline style without a color" do
    document = render(&TestComponent.default/1)

    assert TestDOM.attrs(document, @root, "style") == []
  end

  test "renders the inner block inside the swatch" do
    document = render(&TestComponent.with_content/1)

    assert TestDOM.count(document, ~s(#{@root} [data-test="content"])) == 1
  end

  test "copy renders a button that copies the color by default" do
    document = render(&TestComponent.copyable/1)

    assert TestDOM.count(document, ~s(button[data-element="color_swatch"])) == 1
    assert TestDOM.attrs(document, "button", "type") == ["button"]
    assert TestDOM.attrs(document, "button", "data-copy") == [""]
    assert TestDOM.attrs(document, "button", "data-copy-value") == ["#1D72FE"]
    assert TestDOM.attrs(document, "button", "aria-label") == ["Copy #1D72FE"]
  end

  test "value overrides the color as the copy source" do
    document = render(&TestComponent.copyable_with_value/1)

    assert TestDOM.attrs(document, "button", "data-copy-value") == ["#EC4899"]
    assert TestDOM.attrs(document, "button", "aria-label") == ["Copy #EC4899"]
  end

  test "label names the copy button" do
    document = render(&TestComponent.copyable_with_label/1)

    assert TestDOM.attrs(document, "button", "aria-label") == ["Copy brand blue"]
  end

  test "a caller-supplied aria-label overrides the label" do
    document = render(&TestComponent.copyable_with_aria_label/1)

    assert TestDOM.attrs(document, "button", "aria-label") == ["Copy the accent"]
  end

  test "merges a caller style after the color background" do
    document = render(&TestComponent.with_style/1)

    style = TestDOM.style_vars(document, @root)

    assert style["--fl-color-swatch-color"] == "#1D72FE"
    assert style["margin"] == "1rem"
  end

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, []},
      {&TestComponent.colored/1, []},
      {&TestComponent.with_content/1, []},
      {&TestComponent.copyable/1, []},
      {&TestComponent.copyable_with_value/1, []},
      {&TestComponent.copyable_with_label/1, []},
      {&TestComponent.copyable_with_aria_label/1, []},
      {&TestComponent.with_style/1, []}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.ColorSwatch, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    color_swatch = FlintUI.Base.ColorSwatch

    # success and error are set by the bundled script, never server-rendered
    for fun <- [&TestComponent.default/1, &TestComponent.copyable/1] do
      document = render(fun)
      PartsContract.assert_state(color_swatch, document, "success", false)
      PartsContract.assert_state(color_swatch, document, "error", false)
    end
  end
end
