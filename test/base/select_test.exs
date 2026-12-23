defmodule FlintUI.Base.SelectTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.{PartsContract, TestDOM}

  defmodule TestComponent do
    use Phoenix.Component
    use FlintUI.Base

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

    def label_extras(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        sublabel="Required"
        hint="ISO code"
        description="Where we ship."
        help="You can change this later."
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
      />
      """
    end

    def invalid(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}]}
        errors={["is invalid"]}
      />
      """
    end

    def required(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}]}
        required
      />
      """
    end

    def disabled(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
        value="us"
        disabled
      />
      """
    end

    def multiple(assigns) do
      ~H"""
      <.select
        id="users"
        name="users"
        label="Users"
        multiple
        options={[%{value: "ada", label: "Ada Lovelace"}, %{value: "grace", label: "Grace Hopper"}]}
        value={["ada"]}
      />
      """
    end

    def multiple_tags(assigns) do
      ~H"""
      <.select
        id="users"
        name="users"
        label="Users"
        multiple
        display="tags"
        options={[%{value: "ada", label: "Ada Lovelace"}, %{value: "grace", label: "Grace Hopper"}]}
        value={["ada", "grace"]}
      />
      """
    end

    def tag_overflow_collapse(assigns) do
      ~H"""
      <.select
        id="users"
        name="users"
        label="Users"
        multiple
        display="tags"
        tag_overflow="collapse"
        max={2}
        options={[
          %{value: "ada", label: "Ada Lovelace"},
          %{value: "grace", label: "Grace Hopper"},
          %{value: "alan", label: "Alan Turing"}
        ]}
        value={["ada", "grace"]}
      />
      """
    end

    def searchable(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
        searchable
      />
      """
    end

    def searchable_popup(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
        searchable
        search_mode="popup"
      />
      """
    end

    def creatable(assigns) do
      ~H"""
      <.select
        id="tags"
        name="tags"
        label="Tags"
        options={[%{value: "elixir", label: "Elixir"}]}
        searchable
        creatable
      />
      """
    end

    def load_more(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}]}
        on_load_more="load_more"
        has_more
      />
      """
    end

    def load_more_loading(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}]}
        on_load_more="load_more"
        has_more
        loading_more
      />
      """
    end

    def loading(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}]}
        loading
      />
      """
    end

    def clearable(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
        value="us"
        clearable
      />
      """
    end

    def clearable_empty(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}]}
        clearable
      />
      """
    end

    def grouped(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[
          %{value: "pt", label: "Portugal", group: "Europe"},
          %{value: "us", label: "United States", group: "Americas", description: "North America"},
          %{value: "aq", label: "Antarctica", group: "Other", disabled: true}
        ]}
        value="us"
      />
      """
    end

    def empty_options(assigns) do
      ~H"""
      <.select id="country" name="country" label="Country" options={[]} />
      """
    end

    def empty_slot(assigns) do
      ~H"""
      <.select id="country" name="country" label="Country" options={[]}>
        <:empty><span data-test="empty">Nothing here</span></:empty>
      </.select>
      """
    end

    def header_footer(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}]}
      >
        <:header><span data-test="header">Header</span></:header>
        <:footer><span data-test="footer">Footer</span></:footer>
      </.select>
      """
    end

    def tag_slot(assigns) do
      ~H"""
      <.select
        id="users"
        name="users"
        label="Users"
        multiple
        display="tags"
        options={[%{value: "ada", label: "Ada Lovelace"}, %{value: "grace", label: "Grace Hopper"}]}
        value={["ada"]}
      >
        <:tag :let={option}>
          <span data-test="tag">{option.label}</span>
        </:tag>
      </.select>
      """
    end

    def toggle(assigns) do
      ~H"""
      <.select
        id="user"
        name="user"
        label="User"
        options={[%{value: "ada", label: "Ada Lovelace"}]}
        value="ada"
      >
        <:toggle :let={toggle}>
          <span data-test="toggle">{toggle.label || toggle.placeholder}</span>
        </:toggle>
      </.select>
      """
    end

    def max_height(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={[%{value: "pt", label: "Portugal"}]}
        max_height={320}
      />
      """
    end
  end

  defp render(fun, assigns \\ %{}) do
    render_component(fun, assigns) |> TestDOM.parse()
  end

  # Native input attributes that mirror public props or are hardcoded markup.
  @native_input ~w(type value placeholder autocomplete autocapitalize spellcheck)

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

  test "every rendered part attribute is declared in the schema" do
    scenarios = [
      {&TestComponent.default/1, @native_input},
      # class styles the affix slot wrappers, mirroring the slots' class attr
      {&TestComponent.affixes/1, @native_input ++ ["class"]},
      {&TestComponent.toggle_label/1, @native_input},
      {&TestComponent.toggle_label_empty/1, @native_input},
      {&TestComponent.toggle_label_multiple/1, @native_input},
      {&TestComponent.toggle_label_popup/1, @native_input},
      {&TestComponent.option_slot/1, @native_input},
      {&TestComponent.callbacks/1, @native_input},
      {&TestComponent.label_extras/1, @native_input},
      {&TestComponent.invalid/1, @native_input},
      {&TestComponent.required/1, @native_input},
      {&TestComponent.disabled/1, @native_input ++ ["disabled"]},
      {&TestComponent.multiple/1, @native_input},
      {&TestComponent.multiple_tags/1, @native_input},
      {&TestComponent.tag_overflow_collapse/1, @native_input},
      {&TestComponent.searchable/1, @native_input},
      {&TestComponent.searchable_popup/1, @native_input},
      {&TestComponent.creatable/1, @native_input},
      {&TestComponent.load_more/1, @native_input},
      {&TestComponent.load_more_loading/1, @native_input},
      {&TestComponent.loading/1, @native_input},
      {&TestComponent.clearable/1, @native_input},
      {&TestComponent.clearable_empty/1, @native_input},
      {&TestComponent.grouped/1, @native_input},
      {&TestComponent.empty_options/1, @native_input},
      {&TestComponent.empty_slot/1, @native_input},
      {&TestComponent.header_footer/1, @native_input},
      {&TestComponent.tag_slot/1, @native_input},
      {&TestComponent.toggle/1, @native_input},
      # style mirrors the max_height prop on the listbox
      {&TestComponent.max_height/1, @native_input ++ ["style"]}
    ]

    for {fun, ignore} <- scenarios do
      document = render(fun)
      PartsContract.assert_emitted_declared(FlintUI.Base.Select, document, ignore: ignore)
    end
  end

  test "declared state selectors match the rendered DOM" do
    select = FlintUI.Base.Select

    default = render(&TestComponent.default/1)

    # the server always renders closed; open is client-side only
    PartsContract.assert_state(select, default, "closed")
    PartsContract.assert_state(select, default, "open", false)

    for name <- ~w(multiple maxed creatable disabled invalid required empty loading) do
      PartsContract.assert_state(select, default, name, false)
    end

    multiple = render(&TestComponent.multiple/1)
    PartsContract.assert_state(select, multiple, "multiple")
    PartsContract.assert_state(select, multiple, "maxed", false)

    maxed = render(&TestComponent.tag_overflow_collapse/1)
    PartsContract.assert_state(select, maxed, "multiple")
    PartsContract.assert_state(select, maxed, "maxed")

    creatable = render(&TestComponent.creatable/1)
    PartsContract.assert_state(select, creatable, "creatable")
    PartsContract.assert_state(select, creatable, "loading", false)

    disabled = render(&TestComponent.disabled/1)
    PartsContract.assert_state(select, disabled, "disabled")
    PartsContract.assert_state(select, disabled, "invalid", false)

    invalid = render(&TestComponent.invalid/1)
    PartsContract.assert_state(select, invalid, "invalid")
    PartsContract.assert_state(select, invalid, "required", false)

    required = render(&TestComponent.required/1)
    PartsContract.assert_state(select, required, "required")
    PartsContract.assert_state(select, required, "invalid", false)

    empty = render(&TestComponent.empty_options/1)
    PartsContract.assert_state(select, empty, "empty")
    PartsContract.assert_state(select, empty, "loading", false)

    loading = render(&TestComponent.loading/1)
    PartsContract.assert_state(select, loading, "loading")
    PartsContract.assert_state(select, loading, "empty", false)
  end
end
