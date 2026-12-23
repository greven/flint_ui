defmodule FlintUI.Base.LabelTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def basic(assigns) do
      ~H"""
      <.label for="email" label="Email" />
      """
    end

    def with_sublabel(assigns) do
      ~H"""
      <.label for="email" label="Email" sublabel="Optional" />
      """
    end

    def with_required(assigns) do
      ~H"""
      <.label for="email" label="Email" required />
      """
    end

    def with_description(assigns) do
      ~H"""
      <.label for="email" label="Email" description="We only use this for receipts." />
      """
    end

    def inner_block(assigns) do
      ~H"""
      <.label for="email" label="Ignored">
        <strong>Email</strong>
      </.label>
      """
    end

    def with_rest(assigns) do
      ~H"""
      <.label for="email" label="Email" data-testid="lbl" />
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  @selector ~s([data-element="label"])

  test "renders a native label associated through for" do
    document = render(&TestComponent.basic/1)

    assert TestDOM.count(document, @selector) == 1
    assert TestDOM.attr(document, @selector, "data-part") == "root"

    label = ~s([data-part="label"])
    assert TestDOM.count(document, label) == 1
    assert TestDOM.attr(document, label, "for") == "email"
    assert TestDOM.text(document, label) =~ "Email"

    root = TestDOM.query(document, label)
    assert LazyHTML.tag(root) == ["label"]
  end

  test "renders the sublabel after the label text inside the label" do
    document = render(&TestComponent.with_sublabel/1)

    assert TestDOM.text(document, ~s([data-part="sublabel"])) == "Optional"
    assert TestDOM.text(document, ~s([data-part="label"])) =~ "Optional"
  end

  test "renders a decorative required marker" do
    document = render(&TestComponent.with_required/1)

    assert TestDOM.attr(document, @selector, "data-required") == ""

    marker = ~s([data-part="required"])
    assert TestDOM.count(document, marker) == 1
    assert TestDOM.text(document, marker) == "*"
    assert TestDOM.attr(document, marker, "aria-hidden") == "true"
  end

  test "omits the required marker when not required" do
    document = render(&TestComponent.basic/1)

    assert TestDOM.attr(document, @selector, "data-required") == nil
    assert TestDOM.empty?(document, ~s([data-part="required"]))
  end

  test "renders the description outside the label with a derived id" do
    document = render(&TestComponent.with_description/1)

    description = ~s([data-part="description"])
    assert TestDOM.count(document, description) == 1
    assert TestDOM.attr(document, description, "id") == "email-description"
    assert TestDOM.text(document, description) == "We only use this for receipts."

    # Description is outside the native label
    label_html = document |> TestDOM.query(~s([data-part="label"])) |> LazyHTML.to_html()
    refute label_html =~ "receipts"
  end

  test "custom inner content replaces the label" do
    document = render(&TestComponent.inner_block/1)

    assert TestDOM.text(document, ~s([data-part="label"])) =~ "Email"
    refute TestDOM.text(document, ~s([data-part="label"])) =~ "Ignored"
  end

  test "every rendered part attribute is declared in the schema" do
    # The root renders the caller's `class` prop (empty when unset).
    scenarios = [
      {&TestComponent.basic/1, ["class"]},
      {&TestComponent.with_sublabel/1, ["class"]},
      {&TestComponent.with_required/1, ["class"]},
      {&TestComponent.with_description/1, ["class"]},
      {&TestComponent.inner_block/1, ["class"]},
      {&TestComponent.with_rest/1, ["class", "data-testid"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Label, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    label = FlintUI.Base.Label

    default = render(&TestComponent.basic/1)
    PartsContract.assert_state(label, default, "required", false)

    required = render(&TestComponent.with_required/1)
    PartsContract.assert_state(label, required, "required")

    PartsContract.assert_state(
      label,
      render(&TestComponent.with_description/1),
      "required",
      false
    )
  end
end
