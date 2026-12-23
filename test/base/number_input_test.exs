defmodule FlintUI.Base.NumberInputTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]
  import FlintUI.TestDOM

  alias FlintUI.PartsContract

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def default(assigns) do
      ~H"""
      <.number_input name="price" value="1234.5" />
      """
    end

    def currency(assigns) do
      ~H"""
      <.number_input name="price" value="1234.5" format="currency" currency="USD" />
      """
    end

    def decimal_locale(assigns) do
      ~H"""
      <.number_input name="ratio" value="1234.5" format="decimal" locale="de-DE" />
      """
    end

    def kwd(assigns) do
      ~H"""
      <.number_input name="price" value="1" format="currency" currency="KWD" />
      """
    end

    def missing_currency(assigns) do
      ~H"""
      <.number_input name="price" value="1" format="currency" />
      """
    end

    def sub_minor_step(assigns) do
      ~H"""
      <.number_input
        name="price"
        value="1"
        format="currency"
        currency="USD"
        step="0.001"
      />
      """
    end

    def contract_default(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="5" min="1" max="10" />
      """
    end

    def contract_empty(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" />
      """
    end

    def contract_disabled(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="5" min="1" max="10" disabled />
      """
    end

    def contract_readonly(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="5" readonly />
      """
    end

    def contract_required(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="5" required />
      """
    end

    def contract_invalid(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="5" errors={["is invalid"]} />
      """
    end

    def contract_described(assigns) do
      ~H"""
      <.number_input
        id="qty"
        name="qty"
        label="Quantity"
        description="How many items."
        help="Whole numbers only."
        value="5"
      />
      """
    end

    def contract_at_min(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="1" min="1" max="10" />
      """
    end

    def contract_at_max(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="10" min="1" max="10" />
      """
    end

    def contract_controls_none(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="5" controls="none" />
      """
    end

    def contract_controls_start(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="5" controls="start" />
      """
    end

    def contract_prefix_suffix(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="5" prefix="$" suffix="USD" />
      """
    end

    def contract_currency(assigns) do
      ~H"""
      <.number_input
        id="qty"
        name="qty"
        label="Quantity"
        value="1234.5"
        format="currency"
        currency="USD"
      />
      """
    end

    def contract_slots(assigns) do
      ~H"""
      <.number_input id="qty" name="qty" label="Quantity" value="5">
        <:start class="affix"><span data-test="start">S</span></:start>
        <:end class="affix"><span data-test="end">E</span></:end>
        <:increment_icon><span data-test="inc">+</span></:increment_icon>
        <:decrement_icon><span data-test="dec">-</span></:decrement_icon>
      </.number_input>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> parse()
  end

  defp control_attr(document, name) do
    attr(document, ~s([data-part="control"]), name)
  end

  test "renders the raw control without formatting by default" do
    document = render(&TestComponent.default/1)

    assert attr(document, ~s([data-element="number_input"]), "data-format") == nil
    assert control_attr(document, "name") == "price"
    assert control_attr(document, "value") == "1234.5"
    assert empty?(document, ~s([data-part="raw"]))
  end

  test "formats currency for display while keeping the visible control raw" do
    document = render(&TestComponent.currency/1)
    root = ~s([data-element="number_input"])

    assert attr(document, root, "data-format") == "currency"
    assert attr(document, root, "data-currency") == "USD"
    assert attr(document, root, "data-currency-display") == "symbol"
    assert attr(document, root, "data-step") == "0.01"

    assert control_attr(document, "name") == "price"
    assert control_attr(document, "value") == "1234.5"
    assert control_attr(document, "aria-valuetext") == "$1,234.50"

    assert attr(document, ~s([data-part="raw"]), "type") == "hidden"
    assert attr(document, ~s([data-part="raw"]), "value") == "1234.5"
    assert attr(document, ~s([data-part="raw"]), "name") == nil
  end

  test "defaults the currency step to the currency minor unit" do
    document = render(&TestComponent.kwd/1)
    assert attr(document, ~s([data-element="number_input"]), "data-step") == "0.001"
  end

  test "passes decimal formatting and locale options to the hook" do
    document = render(&TestComponent.decimal_locale/1)
    root = ~s([data-element="number_input"])

    assert attr(document, root, "data-format") == "decimal"
    assert attr(document, root, "data-currency") == nil
    assert attr(document, root, "data-locale") == "de-DE"
    assert control_attr(document, "aria-valuetext") == "1,234.5"
  end

  test "requires a currency when formatting as currency" do
    assert_raise ArgumentError, ~r/expected currency to be an ISO 4217 code/, fn ->
      render(&TestComponent.missing_currency/1)
    end
  end

  test "rejects a currency step finer than the currency minor unit" do
    assert_raise ArgumentError, ~r/expected step to have at most 2 decimal places/, fn ->
      render(&TestComponent.sub_minor_step/1)
    end
  end

  test "every rendered part attribute is declared in the schema" do
    # Native control attributes that mirror public props, plus static ones.
    control_ignores = ["value", "min", "max", "step", "spellcheck", "autocapitalize"]

    scenarios = [
      {&TestComponent.contract_default/1, control_ignores},
      {&TestComponent.contract_empty/1, control_ignores},
      {&TestComponent.contract_disabled/1, control_ignores ++ ["disabled"]},
      {&TestComponent.contract_readonly/1, control_ignores ++ ["readonly"]},
      {&TestComponent.contract_required/1, control_ignores ++ ["required"]},
      {&TestComponent.contract_invalid/1, control_ignores},
      {&TestComponent.contract_described/1, control_ignores},
      {&TestComponent.contract_at_min/1, control_ignores},
      {&TestComponent.contract_at_max/1, control_ignores},
      {&TestComponent.contract_controls_none/1, control_ignores},
      {&TestComponent.contract_controls_start/1, control_ignores},
      {&TestComponent.contract_prefix_suffix/1, control_ignores},
      {&TestComponent.contract_currency/1, control_ignores},
      {&TestComponent.contract_slots/1, control_ignores ++ ["class"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.NumberInput, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    number_input = FlintUI.Base.NumberInput

    default = render(&TestComponent.contract_default/1)

    for name <- ~w(disabled readonly invalid required empty at-min at-max) do
      PartsContract.assert_state(number_input, default, name, false)
    end

    disabled = render(&TestComponent.contract_disabled/1)
    PartsContract.assert_state(number_input, disabled, "disabled")

    readonly = render(&TestComponent.contract_readonly/1)
    PartsContract.assert_state(number_input, readonly, "readonly")

    invalid = render(&TestComponent.contract_invalid/1)
    PartsContract.assert_state(number_input, invalid, "invalid")

    required = render(&TestComponent.contract_required/1)
    PartsContract.assert_state(number_input, required, "required")

    empty = render(&TestComponent.contract_empty/1)
    PartsContract.assert_state(number_input, empty, "empty")

    at_min = render(&TestComponent.contract_at_min/1)
    PartsContract.assert_state(number_input, at_min, "at-min")
    PartsContract.assert_state(number_input, at_min, "at-max", false)

    at_max = render(&TestComponent.contract_at_max/1)
    PartsContract.assert_state(number_input, at_max, "at-max")
    PartsContract.assert_state(number_input, at_max, "at-min", false)
  end
end
