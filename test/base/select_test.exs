defmodule FlintUI.Base.SelectTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def default(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
        value="us"
      />
      """
    end

    def affixes(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
        value="us"
      >
        <:inner_prefix class="fl-text-muted"><span data-test="inner-prefix">@</span></:inner_prefix>
        <:inner_suffix><span data-test="inner-suffix">USD</span></:inner_suffix>
        <:outer_prefix class="fl-px-sm"><span data-test="outer-prefix">https://</span></:outer_prefix>
        <:outer_suffix><span data-test="outer-suffix">.com</span></:outer_suffix>
      </.select>
      """
    end

    def toggle_label(assigns) do
      ~H"""
      <.select
        id="user"
        name="user"
        label="User"
        options={[%{value: "ada", label: "Ada Lovelace"}, %{value: "grace", label: "Grace Hopper"}]}
        value="grace"
        placeholder="Pick a user"
      >
        <:toggle_label :let={toggle}>
          <span data-test="toggle-label">{toggle.label || toggle.placeholder}</span>
        </:toggle_label>
      </.select>
      """
    end

    def toggle_label_empty(assigns) do
      ~H"""
      <.select
        id="user"
        name="user"
        label="User"
        options={[%{value: "ada", label: "Ada Lovelace"}]}
        placeholder="Pick a user"
      >
        <:toggle_label :let={toggle}>
          <span data-test="toggle-label">{toggle.label || toggle.placeholder}</span>
        </:toggle_label>
      </.select>
      """
    end

    def toggle_label_multiple(assigns) do
      ~H"""
      <.select
        id="users"
        name="users"
        label="Users"
        multiple
        options={[%{value: "ada", label: "Ada Lovelace"}, %{value: "grace", label: "Grace Hopper"}]}
        value={["ada", "grace"]}
      >
        <:toggle_label :let={toggle}>
          <span data-test="toggle-label">{toggle.label}</span>
        </:toggle_label>
      </.select>
      """
    end

    def toggle_label_inline(assigns) do
      ~H"""
      <.select
        id="user"
        name="user"
        label="User"
        searchable
        options={[%{value: "ada", label: "Ada Lovelace"}]}
      >
        <:toggle_label :let={toggle}>
          <span data-test="toggle-label">{toggle.label}</span>
        </:toggle_label>
      </.select>
      """
    end

    def toggle_label_popup(assigns) do
      ~H"""
      <.select
        id="user"
        name="user"
        label="User"
        searchable
        search_mode="popup"
        options={[%{value: "ada", label: "Ada Lovelace"}]}
        value="ada"
      >
        <:toggle_label :let={toggle}>
          <span data-test="toggle-label">{toggle.label}</span>
        </:toggle_label>
      </.select>
      """
    end

    def option_slot(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
        value="us"
      >
        <:option :let={option}>
          <span data-test="option-content">{option.label}</span>
        </:option>
      </.select>
      """
    end

    def callbacks(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
        value="pt"
        on_change="country_changed"
        on_highlight="country_highlighted"
        on_close="country_closed"
      />
      """
    end
  end

  defp render(fun, assigns \\ %{}) do
    render_component(fun, assigns) |> TestDOM.parse()
  end

  test "renders the control row with the trigger inside the control" do
    document = render(&TestComponent.default/1)

    assert TestDOM.count(document, ~s([data-part="row"] > [data-part="control"])) == 1
    assert TestDOM.count(document, ~s([data-part="control"] > [data-part="trigger"])) == 1
    assert TestDOM.count(document, ~s([data-part="search"])) == 1
    assert TestDOM.count(document, ~s([data-part="indicator"])) == 1
  end

  test "renders inner and outer affix slots with their wrapper classes" do
    document = render(&TestComponent.affixes/1)

    control = ~s([data-part="control"])
    row = ~s([data-part="row"])

    assert TestDOM.count(
             document,
             "#{row} > [data-part=\"outer_prefix\"] [data-test=\"outer-prefix\"]"
           ) == 1

    assert TestDOM.count(
             document,
             "#{row} > [data-part=\"outer_suffix\"] [data-test=\"outer-suffix\"]"
           ) == 1

    assert TestDOM.count(
             document,
             "#{control} > [data-part=\"inner_prefix\"] [data-test=\"inner-prefix\"]"
           ) == 1

    assert TestDOM.count(
             document,
             "#{control} > [data-part=\"inner_suffix\"] [data-test=\"inner-suffix\"]"
           ) == 1

    assert TestDOM.attr(document, ~s([data-part="inner_prefix"]), "class") == "fl-text-muted"
    assert TestDOM.attr(document, ~s([data-part="outer_prefix"]), "class") == "fl-px-sm"
  end

  test "an inner suffix replaces the default indicator" do
    document = render(&TestComponent.affixes/1)

    assert TestDOM.empty?(document, ~s([data-part="indicator"]))
    assert TestDOM.count(document, ~s([data-part="inner_suffix"])) == 1
  end

  test "toggle_label renders per-option content and marks the selected item" do
    document = render(&TestComponent.toggle_label/1)

    assert TestDOM.count(document, ~s([data-toggle-label])) == 1
    assert TestDOM.count(document, ~s([data-part="toggle_label_item"])) == 3
    assert TestDOM.count(document, ~s([data-part="toggle_label_item"][data-selected])) == 1

    assert TestDOM.text(
             document,
             ~s([data-part="toggle_label_item"][data-selected] [data-test="toggle-label"])
           ) == "Grace Hopper"

    assert TestDOM.text(
             document,
             ~s([data-part="toggle_label_item"][data-value="ada"] [data-test="toggle-label"])
           ) == "Ada Lovelace"
  end

  test "toggle_label placeholder item is selected when no value is set" do
    document = render(&TestComponent.toggle_label_empty/1)

    assert TestDOM.text(
             document,
             ~s([data-part="toggle_label_item"][data-selected] [data-test="toggle-label"])
           ) == "Pick a user"

    assert TestDOM.attr(
             document,
             ~s([data-part="toggle_label_item"][data-selected]),
             "data-value"
           ) == nil
  end

  test "toggle_label renders a selected item for each multiple value" do
    document = render(&TestComponent.toggle_label_multiple/1)

    assert TestDOM.count(document, ~s([data-part="toggle_label_item"][data-selected])) == 2

    assert TestDOM.count(
             document,
             ~s([data-part="toggle_label_item"][data-value="ada"][data-selected])
           ) == 1

    assert TestDOM.count(
             document,
             ~s([data-part="toggle_label_item"][data-value="grace"][data-selected])
           ) == 1
  end

  test "toggle_label requires popup search mode when searchable" do
    assert_raise ArgumentError, ~r/:toggle_label slot requires search_mode="popup"/, fn ->
      render(&TestComponent.toggle_label_inline/1)
    end

    document = render(&TestComponent.toggle_label_popup/1)
    assert TestDOM.count(document, ~s([data-toggle-label])) == 1
    assert TestDOM.count(document, ~s([data-part="popup_search"])) == 1
  end

  test ":option replaces the option content and keeps the selected check indicator" do
    document = render(&TestComponent.option_slot/1)

    assert TestDOM.count(document, ~s([data-part="option"][data-custom])) == 2

    assert TestDOM.count(
             document,
             ~s([data-part="option"] [data-test="option-content"])
           ) == 2

    assert TestDOM.count(
             document,
             ~s([data-part="option"] > [data-part="option_indicator"])
           ) == 2

    assert TestDOM.attr(
             document,
             ~s([data-part="option"][aria-selected="true"] > [data-part="option_indicator"]),
             "aria-hidden"
           ) == "true"
  end

  test "forwards selection, highlight, and close callbacks to the hook" do
    document = render(&TestComponent.callbacks/1)
    root = ~s([data-element="select"])

    assert TestDOM.attr(document, root, "data-on-change") == "country_changed"
    assert TestDOM.attr(document, root, "data-on-highlight") == "country_highlighted"
    assert TestDOM.attr(document, root, "data-on-close") == "country_closed"
  end
end
