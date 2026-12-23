defmodule FlintUI.Base.ToggleGroupTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

    def single(assigns) do
      ~H"""
      <.toggle_group id="align" label="Alignment" value="left">
        <:toggle value="left" label="Left" />
        <:toggle value="center" label="Center" />
        <:toggle value="right" label="Right" />
      </.toggle_group>
      """
    end

    def unselected(assigns) do
      ~H"""
      <.toggle_group id="align" label="Alignment">
        <:toggle value="left" label="Left" />
        <:toggle value="center" label="Center" />
      </.toggle_group>
      """
    end

    def multiple(assigns) do
      ~H"""
      <.toggle_group id="format" label="Formatting" multiple value={["bold", "italic"]}>
        <:toggle value="bold" label="Bold" />
        <:toggle value="italic" label="Italic" />
        <:toggle value="underline" label="Underline" />
      </.toggle_group>
      """
    end

    def with_name(assigns) do
      ~H"""
      <.toggle_group id="align" name="align" value="left">
        <:toggle value="left" label="Left" />
        <:toggle value="center" label="Center" />
      </.toggle_group>
      """
    end

    def multiple_with_name(assigns) do
      ~H"""
      <.toggle_group id="format" name="format" multiple value={["bold", "italic"]}>
        <:toggle value="bold" label="Bold" />
        <:toggle value="italic" label="Italic" />
      </.toggle_group>
      """
    end

    def configured(assigns) do
      ~H"""
      <.toggle_group
        id="options"
        label="Options"
        orientation="vertical"
        loop={false}
        disabled
        on_change="options_changed"
      >
        <:toggle value="a" label="A" icon="lucide-a" class="opt-a" />
        <:toggle value="b" aria_label="Option B" disabled />
      </.toggle_group>
      """
    end

    def item_disabled(assigns) do
      ~H"""
      <.toggle_group id="align" label="Alignment" value="left">
        <:toggle value="left" label="Left" />
        <:toggle value="center" label="Center" disabled />
      </.toggle_group>
      """
    end

    def all_pressed(assigns) do
      ~H"""
      <.toggle_group id="format" label="Formatting" multiple value={["bold", "italic"]}>
        <:toggle value="bold" label="Bold" />
        <:toggle value="italic" label="Italic" />
      </.toggle_group>
      """
    end

    def disabled_with_name(assigns) do
      ~H"""
      <.toggle_group id="align" name="align" value="left" disabled>
        <:toggle value="left" label="Left" />
        <:toggle value="center" label="Center" />
      </.toggle_group>
      """
    end

    def with_form(assigns) do
      ~H"""
      <.toggle_group id="align" name="align" value="left" form="profile">
        <:toggle value="left" label="Left" />
        <:toggle value="center" label="Center" />
      </.toggle_group>
      """
    end
  end

  defp render(fun) do
    render_component(fun, %{}) |> TestDOM.parse()
  end

  defp item_sel(value), do: ~s([data-part="item"][data-value="#{value}"])

  test "renders a single-selection radiogroup with roving tabindex" do
    document = render(&TestComponent.single/1)
    root = ~s([data-element="toggle_group"])

    assert TestDOM.attr(document, root, "role") == "radiogroup"
    assert TestDOM.attr(document, root, "aria-label") == "Alignment"
    assert TestDOM.attr(document, root, "phx-hook") == "FlintUI.ToggleGroup"
    assert TestDOM.attr(document, root, "data-value") == "left"
    assert TestDOM.attr(document, root, "data-multiple") == nil
    assert TestDOM.attr(document, root, "data-orientation") == "horizontal"
    assert TestDOM.attr(document, root, "data-loop") == "true"

    assert TestDOM.count(document, ~s([role="radio"])) == 3
    assert TestDOM.attr(document, item_sel("left"), "aria-checked") == "true"
    assert TestDOM.attr(document, item_sel("left"), "data-state") == "on"
    assert TestDOM.attr(document, item_sel("left"), "tabindex") == "0"
    assert TestDOM.attr(document, item_sel("center"), "tabindex") == "-1"
  end

  test "puts the tab stop on the first enabled option when nothing is selected" do
    document = render(&TestComponent.unselected/1)

    assert TestDOM.attr(document, ~s([data-element="toggle_group"]), "data-value") == nil
    assert TestDOM.attr(document, item_sel("left"), "tabindex") == "0"
    assert TestDOM.attr(document, item_sel("center"), "tabindex") == "-1"
  end

  test "renders multiple mode as pressed buttons with a JSON value list" do
    document = render(&TestComponent.multiple/1)
    root = ~s([data-element="toggle_group"])

    assert TestDOM.attr(document, root, "role") == "group"
    assert TestDOM.attr(document, root, "data-multiple") == ""
    assert TestDOM.attr(document, root, "data-values") == JSON.encode!(["bold", "italic"])

    assert TestDOM.empty?(document, ~s([role="radio"]))
    assert TestDOM.attr(document, item_sel("bold"), "aria-pressed") == "true"
    assert TestDOM.attr(document, item_sel("italic"), "aria-pressed") == "true"
    assert TestDOM.attr(document, item_sel("underline"), "aria-pressed") == "false"
  end

  test "mirrors the single value into one hidden input" do
    document = render(&TestComponent.with_name/1)
    input = ~s([data-toggle-group-input])

    assert TestDOM.count(document, input) == 1
    assert TestDOM.attr(document, input, "type") == "hidden"
    assert TestDOM.attr(document, input, "name") == "align"
    assert TestDOM.attr(document, input, "value") == "left"
  end

  test "mirrors multiple values into name[] hidden inputs" do
    document = render(&TestComponent.multiple_with_name/1)

    assert TestDOM.count(document, ~s([data-toggle-group-input])) == 2

    assert TestDOM.attrs(document, ~s([data-toggle-group-input]), "name") == [
             "format[]",
             "format[]"
           ]

    assert TestDOM.attrs(document, ~s([data-toggle-group-input]), "value") == ["bold", "italic"]
  end

  test "maps orientation, loop, disabled, on_change, and item attributes" do
    document = render(&TestComponent.configured/1)
    root = ~s([data-element="toggle_group"])

    assert TestDOM.attr(document, root, "data-orientation") == "vertical"
    assert TestDOM.attr(document, root, "data-loop") == "false"
    assert TestDOM.attr(document, root, "data-disabled") == ""
    assert TestDOM.attr(document, root, "data-on-change") == "options_changed"

    assert TestDOM.attr(document, item_sel("a"), "class") == "opt-a"
    assert TestDOM.count(document, ~s(#{item_sel("a")} [data-element="icon"])) == 1
    assert TestDOM.attr(document, item_sel("b"), "aria-label") == "Option B"
    assert TestDOM.attr(document, item_sel("b"), "data-disabled") == ""
  end

  test "every rendered part attribute is declared in the schema" do
    # The root always renders class={@class} (empty while unset) and the item
    # class mirrors the slot's class prop: both mirror public props.
    scenarios = [
      {&TestComponent.unselected/1, ["class"]},
      {&TestComponent.single/1, ["class"]},
      {&TestComponent.multiple/1, ["class"]},
      {&TestComponent.with_name/1, ["class"]},
      {&TestComponent.multiple_with_name/1, ["class"]},
      {&TestComponent.configured/1, ["class"]},
      {&TestComponent.item_disabled/1, ["class"]},
      {&TestComponent.all_pressed/1, ["class"]},
      # the hidden input's disabled mirrors the group's disabled prop
      {&TestComponent.disabled_with_name/1, ["class", "disabled"]},
      # the hidden input's form passes through :rest
      {&TestComponent.with_form/1, ["class", "form"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.ToggleGroup, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    toggle_group = FlintUI.Base.ToggleGroup

    default = render(&TestComponent.unselected/1)
    PartsContract.assert_state(toggle_group, default, "on", false)
    PartsContract.assert_state(toggle_group, default, "disabled", false)
    PartsContract.assert_state(toggle_group, default, "item-disabled", false)

    # one item on, one off
    selected = render(&TestComponent.with_name/1)
    PartsContract.assert_state(toggle_group, selected, "on")
    PartsContract.assert_state(toggle_group, selected, "off")
    PartsContract.assert_state(toggle_group, selected, "disabled", false)
    PartsContract.assert_state(toggle_group, selected, "item-disabled", false)

    # only the underline option is off
    multiple = render(&TestComponent.multiple/1)
    PartsContract.assert_state(toggle_group, multiple, "off")
    PartsContract.assert_state(toggle_group, multiple, "disabled", false)
    PartsContract.assert_state(toggle_group, multiple, "item-disabled", false)

    # every option is pressed, so none is off
    all_pressed = render(&TestComponent.all_pressed/1)
    PartsContract.assert_state(toggle_group, all_pressed, "off", false)
    PartsContract.assert_state(toggle_group, all_pressed, "disabled", false)
    PartsContract.assert_state(toggle_group, all_pressed, "item-disabled", false)

    # one disabled option, group enabled: one on, one off, one item-disabled
    item_disabled = render(&TestComponent.item_disabled/1)
    PartsContract.assert_state(toggle_group, item_disabled, "on")
    PartsContract.assert_state(toggle_group, item_disabled, "off")
    PartsContract.assert_state(toggle_group, item_disabled, "item-disabled")
    PartsContract.assert_state(toggle_group, item_disabled, "disabled", false)

    group_disabled = render(&TestComponent.configured/1)
    PartsContract.assert_state(toggle_group, group_disabled, "disabled")
    PartsContract.assert_state(toggle_group, group_disabled, "on", false)
  end
end
