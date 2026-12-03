defmodule FlintUI.Base.SelectTest do
  use ExUnit.Case, async: true

  import Phoenix.LiveViewTest, only: [render_component: 2]

  alias FlintUI.TestDOM

  defmodule TestComponent do
    use FlintUI

    def basic(assigns) do
      ~H"""
      <.select
        id={@id}
        name={@name}
        label={@label}
        hint={@hint}
        placeholder={@placeholder}
        options={@options}
        value={@value}
        errors={@errors}
        multiple={@multiple}
        display={@display}
        tag_overflow={@tag_overflow}
        max={@max}
        searchable={@searchable}
        search_mode={@search_mode}
        search_label={@search_label}
        search_threshold={@search_threshold}
        on_search={@on_search}
        search_debounce={@search_debounce}
        loading={@loading}
        loading_message={@loading_message}
        empty_message={@empty_message}
        clearable={@clearable}
        disabled={@disabled}
        required={@required}
        max_height={@max_height}
        placement={@placement}
      />
      """
    end

    def field_select(assigns) do
      ~H"""
      <.select field={@field} label="Tags" options={@options} multiple />
      """
    end

    def field_error(assigns) do
      ~H"""
      <.select field={@field} label="Country" options={@options} />
      """
    end

    def custom_option(assigns) do
      ~H"""
      <.select id="member" name="member" label="Member" options={[%{value: "ada", label: "Ada"}]}>
        <:option :let={option}>
          <span data-test="custom">{option.label}</span>
        </:option>
      </.select>
      """
    end

    def custom_tag(assigns) do
      ~H"""
      <.select
        id="tags"
        name="tags"
        label="Tags"
        options={[%{value: "pt", label: "Portugal"}, %{value: "us", label: "United States"}]}
        value={["pt"]}
        multiple
        display="tags"
      >
        <:tag :let={option}>
          <span data-test="custom-tag">{option.label}!</span>
        </:tag>
      </.select>
      """
    end

    def custom_toggle(assigns) do
      ~H"""
      <.select
        id="assignee"
        name="assignee"
        label="Assignee"
        options={[%{value: "ada", label: "Ada"}, %{value: "grace", label: "Grace"}]}
        value="grace"
        clearable
      >
        <:toggle :let={toggle}>
          <span data-test="custom-toggle" data-value={toggle.value}>
            {toggle.label}
          </span>
        </:toggle>
      </.select>
      """
    end

    def custom_toggle_actions(assigns) do
      ~H"""
      <.select id="assignee" name="assignee" options={[%{value: "grace", label: "Grace"}]} value="grace">
        <:toggle :let={toggle}>
          <span data-test="custom-toggle">{toggle.label}</span>
          <button {toggle.clear} data-test="custom-clear">Clear</button>
          <span {toggle.indicator} data-test="custom-indicator"></span>
        </:toggle>
      </.select>
      """
    end

    def custom_toggle_popup(assigns) do
      ~H"""
      <.select
        id="assignee"
        name="assignee"
        label="Assignee"
        options={[%{value: "ada", label: "Ada"}, %{value: "grace", label: "Grace"}]}
        value="grace"
        searchable
        search_mode="popup"
      >
        <:toggle :let={toggle}>
          <span data-test="custom-toggle">{toggle.label}</span>
        </:toggle>
      </.select>
      """
    end

    def custom_toggle_inline_search(assigns) do
      ~H"""
      <.select
        id="assignee"
        name="assignee"
        label="Assignee"
        options={[%{value: "grace", label: "Grace"}]}
        searchable
      >
        <:toggle :let={toggle}>
          <span>{toggle.label}</span>
        </:toggle>
      </.select>
      """
    end

    def empty_slot(assigns) do
      ~H"""
      <.select id="empty" name="empty" label="Empty" options={[]}>
        <:empty>Nothing here</:empty>
      </.select>
      """
    end

    def header_footer(assigns) do
      ~H"""
      <.select id="filter" name="filter" label="Filter" options={[%{value: "a", label: "A"}]}>
        <:header><span data-test="header">Recent</span></:header>
        <:footer><span data-test="footer">1 result</span></:footer>
      </.select>
      """
    end

    def generated(assigns) do
      ~H"""
      <.select name="user[country]" label="Country" options={[]} />
      """
    end

    def custom_loading(assigns) do
      ~H"""
      <.select
        id="country"
        name="country"
        label="Country"
        options={@options}
        searchable
        on_search="search_countries"
        loading
      >
        <:loading_indicator>
          <span data-test="custom-loading">Finding countries</span>
        </:loading_indicator>
      </.select>
      """
    end
  end

  @options [
    %{value: "pt", label: "Portugal", keywords: ["lisbon"]},
    %{value: "us", label: "United States", description: "Americas"},
    %{value: "aq", label: "Antarctica", disabled: true}
  ]

  @defaults %{
    id: "country",
    name: "user[country]",
    label: "Country",
    hint: nil,
    placeholder: "Select a country",
    options: @options,
    value: "pt",
    errors: [],
    multiple: false,
    display: "text",
    tag_overflow: "wrap",
    max: nil,
    searchable: false,
    search_mode: "inline",
    search_label: "Search options",
    search_threshold: 0,
    on_search: nil,
    search_debounce: 300,
    loading: false,
    loading_message: "Loading options",
    empty_message: "No options",
    clearable: false,
    disabled: false,
    required: false,
    max_height: nil,
    placement: "bottom"
  }

  defp render(overrides \\ %{}) do
    assigns = Map.merge(@defaults, Map.new(overrides))
    render_component(&TestComponent.basic/1, assigns) |> TestDOM.parse()
  end

  defp root(_html), do: ~s([data-element="select"][data-part="root"])
  defp attr(html, selector, name), do: TestDOM.attr(html, selector, name)

  test "renders the root, combobox, listbox, and options" do
    html = render()

    assert attr(html, root(html), "id") == "country"
    assert attr(html, root(html), "phx-hook") == "FlintUI.Select"
    assert attr(html, root(html), "data-state") == "closed"
    assert attr(html, root(html), "data-values") == ~s(["pt"])
    assert attr(html, root(html), "data-multiple") == nil
    assert attr(html, root(html), "data-searchable") == nil
    assert attr(html, root(html), "data-search-mode") == "inline"
    assert attr(html, root(html), "data-tag-overflow") == "wrap"
    assert attr(html, root(html), "data-search-threshold") == "0"
    assert attr(html, root(html), "data-max") == nil
    assert attr(html, root(html), "data-maxed") == nil

    assert attr(html, ~s([data-part="search"]), "role") == "combobox"
    assert attr(html, ~s([data-part="search"]), "aria-controls") == "country-listbox"
    assert attr(html, ~s([data-part="search"]), "readonly") == ""
    assert attr(html, ~s([data-part="search"]), "value") == "Portugal"

    assert attr(html, ~s([data-part="listbox"]), "role") == "listbox"
    assert attr(html, ~s([data-part="listbox"]), "aria-labelledby") == "country-label"
    assert attr(html, ~s([data-part="listbox"]), "aria-multiselectable") == nil

    options = TestDOM.query(html, ~s([data-part="option"]))
    assert Enum.count(options) == 3
    assert attr(html, ~s([data-part="option"][data-value="pt"]), "aria-selected") == "true"
    assert attr(html, ~s([data-part="option"][data-value="us"]), "aria-selected") == "false"
    assert attr(html, ~s([data-part="option"][data-value="aq"]), "aria-disabled") == "true"
    assert attr(html, ~s([data-part="option"][data-value="aq"]), "data-disabled") == ""
    assert attr(html, ~s([data-part="option"][data-value="pt"]), "data-label") == "Portugal"
    assert attr(html, ~s([data-part="option"][data-value="us"]), "data-description") == "Americas"
    assert attr(html, ~s([data-part="option"][data-value="pt"]), "data-keywords") == "lisbon"
  end

  test "renders the label, hint, and errors with linked ids" do
    html = render(hint: "Pick one.", errors: ["is required"])

    assert attr(html, ~s([data-part="label"]), "for") == "country-combobox"
    assert attr(html, ~s([data-part="label"]), "id") == "country-label"
    assert TestDOM.text(html, ~s([data-part="label"])) == "Country"

    assert attr(html, ~s([data-part="hint"]), "id") == "country-hint"
    assert TestDOM.text(html, ~s([data-part="hint"])) == "Pick one."
    assert attr(html, ~s([data-part="error"]), "id") == "country-error-1"
    assert TestDOM.text(html, ~s([data-part="error"])) =~ "is required"

    assert attr(html, ~s([data-part="search"]), "aria-describedby") ==
             "country-hint country-error-1"

    assert attr(html, ~s([data-part="search"]), "aria-invalid") == "true"
    assert attr(html, root(html), "data-invalid") == ""
  end

  test "renders a hidden input for the selected value" do
    html = render()

    hidden = TestDOM.query(html, ~s(input[type="hidden"][data-select-value]))
    assert Enum.count(hidden) == 1
    assert attr(html, ~s(input[type="hidden"][data-select-value]), "name") == "user[country]"
    assert attr(html, ~s(input[type="hidden"][data-select-value]), "value") == "pt"
  end

  test "renders an empty hidden value for a single select without a value" do
    html = render(value: nil)

    assert attr(html, root(html), "data-values") == "[]"
    assert attr(html, ~s([data-part="search"]), "value") == ""
    assert attr(html, ~s(input[type="hidden"][data-select-value]), "value") == ""
  end

  test "renders multiple values as comma-separated text and repeated hidden inputs" do
    html = render(multiple: true, name: "user[tags]", value: ["pt", "us"])

    assert attr(html, root(html), "data-multiple") == ""
    assert attr(html, root(html), "data-display") == "text"
    assert attr(html, root(html), "data-values") == ~s(["pt","us"])
    assert attr(html, ~s([data-part="listbox"]), "aria-multiselectable") == "true"
    assert attr(html, ~s([data-part="search"]), "value") == "Portugal, United States"

    assert TestDOM.empty?(html, ~s([data-part="chips"]))
    assert TestDOM.empty?(html, ~s([data-part="chip"]))

    hidden = TestDOM.query(html, ~s(input[type="hidden"][data-select-value]))
    assert Enum.count(hidden) == 2
    assert attr(html, ~s(input[name="user[tags][]"]), "name") == "user[tags][]"
    assert TestDOM.attrs(html, ~s(input[name="user[tags][]"]), "value") == ["pt", "us"]
  end

  test "renders multiple values as removable tags with display tags" do
    html = render(multiple: true, display: "tags", name: "user[tags]", value: ["pt", "us"])

    assert attr(html, root(html), "data-display") == "tags"
    assert attr(html, ~s([data-part="search"]), "value") == ""
    assert attr(html, ~s([data-part="search"]), "placeholder") == nil

    chips = TestDOM.query(html, ~s([data-part="chip"]))
    assert Enum.count(chips) == 2
    assert TestDOM.text(html, ~s([data-part="chips"])) =~ "Portugal"
    assert attr(html, ~s([data-part="chip_remove"]), "aria-label") == "Remove Portugal"

    hidden = TestDOM.query(html, ~s(input[type="hidden"][data-select-value]))
    assert Enum.count(hidden) == 2
    assert TestDOM.attrs(html, ~s(input[name="user[tags][]"]), "value") == ["pt", "us"]
  end

  test "renders the custom tag slot and a template per option" do
    html = render_component(&TestComponent.custom_tag/1, %{}) |> TestDOM.parse()

    assert TestDOM.text(html, ~s([data-part="chip"])) =~ "Portugal!"
    assert attr(html, ~s([data-part="chip_remove"]), "aria-label") == "Remove Portugal"

    templates = TestDOM.query(html, "template[data-select-tag-template]")
    assert Enum.count(templates) == 2
    assert TestDOM.text(html, ~s(template[data-value="us"])) =~ "United States!"
  end

  test "replaces the visible control with the custom toggle slot" do
    html = render_component(&TestComponent.custom_toggle/1, %{}) |> TestDOM.parse()

    assert attr(html, ~s([data-part="control"]), "data-custom-toggle") == ""
    refute attr(html, ~s([data-part="control"]), "data-field-control")

    items = TestDOM.query(html, ~s([data-part="toggle_label_item"]))
    assert Enum.count(items) == 3

    selected = ~s([data-part="toggle_label_item"][data-selected] [data-test="custom-toggle"])
    assert TestDOM.text(html, selected) == "Grace"
    assert attr(html, selected, "data-value") == "grace"

    assert attr(html, ~s([data-part="search"]), "role") == "combobox"
    assert attr(html, ~s([data-part="search"]), "value") == "Grace"
    assert TestDOM.empty?(html, ~s([data-part="indicator"]))
    assert TestDOM.empty?(html, ~s([data-part="clear"]))

    assert attr(html, ~s(input[type="hidden"][data-select-value]), "value") == "grace"
  end

  test "passes the default clear and indicator attributes to the custom toggle" do
    html = render_component(&TestComponent.custom_toggle_actions/1, %{}) |> TestDOM.parse()

    selected = ~s([data-part="toggle_label_item"][data-selected])
    clear = ~s(#{selected} [data-test="custom-clear"])

    assert attr(html, clear, "data-part") == "clear"
    assert attr(html, clear, "type") == "button"
    refute attr(html, clear, "hidden")
    assert attr(html, ~s(#{selected} [data-test="custom-indicator"]), "data-part") == "indicator"
  end

  test "allows the custom toggle with popup search" do
    html = render_component(&TestComponent.custom_toggle_popup/1, %{}) |> TestDOM.parse()

    assert attr(html, root(html), "data-search-mode") == "popup"
    assert attr(html, ~s([data-part="search"]), "readonly") == ""

    assert TestDOM.text(
             html,
             ~s([data-part="toggle_label_item"][data-selected] [data-test="custom-toggle"])
           ) == "Grace"

    refute TestDOM.empty?(html, ~s([data-part="search_header"]))
  end

  test "rejects the custom toggle with inline search" do
    assert_raise ArgumentError, ~r/:toggle slot requires search_mode="popup"/, fn ->
      render_component(&TestComponent.custom_toggle_inline_search/1, %{})
    end
  end

  test "collapses tags into an overflow count tag" do
    html =
      render(multiple: true, display: "tags", tag_overflow: "collapse", value: ["pt", "us"])

    assert attr(html, root(html), "data-tag-overflow") == "collapse"

    overflow = ~s([data-part="chip_overflow"])
    assert attr(html, overflow, "role") == "status"
    assert attr(html, overflow, "hidden") == ""
    assert TestDOM.text(html, overflow) == "+0"

    assert TestDOM.text(html, overflow) ==
             "+" <> TestDOM.text(html, ~s([data-part="chip_overflow_count"]))
  end

  test "ignores tag overflow outside multiple tag mode" do
    html = render(tag_overflow: "collapse")

    assert attr(html, root(html), "data-tag-overflow") == "wrap"
    assert TestDOM.empty?(html, ~s([data-part="chip_overflow"]))
  end

  test "ignores display tags for a single select" do
    html = render(display: "tags")

    assert attr(html, root(html), "data-display") == "text"
    assert TestDOM.empty?(html, ~s([data-part="chips"]))
  end

  test "renders no hidden input for an empty multiple select" do
    html = render(multiple: true, name: "user[tags]", value: [])

    assert TestDOM.empty?(html, ~s(input[type="hidden"][data-select-value]))
    assert attr(html, root(html), "data-values") == "[]"
    assert attr(html, ~s([data-part="search"]), "aria-required") == nil
  end

  test "marks unselected options unavailable when multiple reaches max" do
    html = render(multiple: true, max: 1, value: ["pt"])

    assert attr(html, root(html), "data-max") == "1"
    assert attr(html, root(html), "data-maxed") == ""
    assert attr(html, ~s([data-part="option"][data-value="pt"]), "aria-disabled") == nil
    assert attr(html, ~s([data-part="option"][data-value="us"]), "aria-disabled") == "true"
    assert attr(html, ~s([data-part="option"][data-value="us"]), "data-disabled") == nil
    assert attr(html, ~s([data-part="option"][data-value="aq"]), "data-disabled") == ""
  end

  test "keeps options available below the max" do
    html = render(multiple: true, max: 2, value: ["pt"])

    assert attr(html, root(html), "data-maxed") == nil
    assert attr(html, ~s([data-part="option"][data-value="us"]), "aria-disabled") == nil
  end

  test "exposes the search threshold" do
    html = render(searchable: true, search_threshold: 3)

    assert attr(html, root(html), "data-search-threshold") == "3"
  end

  test "derives id, name, and value from a form field" do
    form = Phoenix.Component.to_form(%{"tags" => ["elixir"]}, as: :user)

    html =
      render_component(&TestComponent.field_select/1, %{field: form[:tags], options: @options})
      |> TestDOM.parse()

    assert attr(html, root(html), "id") == "user_tags"
    assert attr(html, ~s([data-part="search"]), "id") == "user_tags-combobox"
    assert attr(html, ~s(input[type="hidden"][data-select-value]), "name") == "user[tags][]"
    assert attr(html, ~s(input[type="hidden"][data-select-value]), "value") == "elixir"
  end

  test "uses a field's errors and links them from the combobox" do
    form =
      Phoenix.Component.to_form(
        %{"country" => "pt"},
        as: :user,
        errors: [country: {"is not supported", []}]
      )

    html =
      render_component(&TestComponent.field_error/1, %{field: form[:country], options: @options})
      |> TestDOM.parse()

    assert attr(html, root(html), "data-invalid") == ""
    assert attr(html, ~s([data-part="search"]), "aria-invalid") == "true"

    assert attr(html, ~s([data-part="search"]), "aria-describedby") ==
             "user_country-error-1"

    assert TestDOM.text(html, ~s([data-part="error"])) =~ "is not supported"
  end

  test "derives a stable id from the name when no id is given" do
    html = render_component(&TestComponent.generated/1, %{}) |> TestDOM.parse()

    assert attr(html, root(html), "id") == "fl-select-user-country"
  end

  test "searchable makes the input editable and advertises autocomplete" do
    html = render(searchable: true)

    assert attr(html, ~s([data-part="search"]), "readonly") == nil
    assert attr(html, ~s([data-part="search"]), "aria-autocomplete") == "list"
    assert attr(html, root(html), "data-searchable") == ""
    assert attr(html, root(html), "data-search-mode") == "inline"
  end

  test "moves search into the popup with search_mode popup" do
    html = render(searchable: true, search_mode: "popup", search_label: "Find country")

    search = ~s([data-part="search"])
    popup_search = ~s([data-part="popup_search"])

    assert attr(html, root(html), "data-search-mode") == "popup"
    assert attr(html, search, "readonly") == ""
    assert attr(html, search, "aria-autocomplete") == nil
    assert attr(html, search, "aria-controls") == "country-listbox"

    assert attr(html, popup_search, "role") == "searchbox"
    assert attr(html, popup_search, "aria-label") == "Find country"
    assert attr(html, popup_search, "aria-controls") == "country-listbox"

    assert attr(html, ~s([data-part="search_header"] > [data-part="popup_search"]), "id") ==
             "country-popup-search"

    icon = ~s([data-part="search_header"] > [data-part="popup_search_icon"])

    assert attr(html, icon, "aria-hidden") == "true"

    assert attr(html, ~s([data-part="content"] > [data-part="search_header"]), "data-part") ==
             "search_header"

    refute attr(html, ~s([data-part="search_header"]), "hidden")
  end

  test "does not render a popup search field in inline mode" do
    html = render(searchable: true)

    assert TestDOM.empty?(html, ~s([data-part="search_header"]))
    assert TestDOM.empty?(html, ~s([data-part="popup_search"]))
    assert TestDOM.empty?(html, ~s([data-part="popup_search_icon"]))
  end

  test "ignores search mode when the select is not searchable" do
    html = render(search_mode: "popup")

    assert attr(html, root(html), "data-search-mode") == "inline"
    assert TestDOM.empty?(html, ~s([data-part="popup_search"]))
  end

  test "renders server search data hooks and the loading state" do
    html =
      render(
        searchable: true,
        on_search: "search_countries",
        search_debounce: 500,
        empty_message: "No countries found for %{query}."
      )

    assert attr(html, root(html), "data-on-search") == "search_countries"
    assert attr(html, root(html), "data-search-debounce") == "500"
    assert attr(html, root(html), "data-loading") == nil
    assert attr(html, root(html), "data-empty-message") == "No countries found for %{query}."

    assert attr(html, ~s([data-part="listbox"]), "aria-busy") == nil
    assert attr(html, ~s([data-part="loading"]), "role") == "status"
    assert attr(html, ~s([data-part="loading"]), "aria-live") == "polite"
    assert attr(html, ~s([data-part="loading"]), "hidden") == ""
    assert attr(html, ~s([data-part="empty"]), "role") == "status"
    assert attr(html, ~s([data-part="empty"]), "aria-live") == "polite"
  end

  test "renders the loading row while loading" do
    html =
      render(
        searchable: true,
        on_search: "search_countries",
        loading: true,
        loading_message: "Searching countries"
      )

    assert attr(html, root(html), "data-loading") == ""
    assert attr(html, ~s([data-part="content"]), "data-loading") == ""
    assert attr(html, ~s([data-part="listbox"]), "aria-busy") == "true"
    assert attr(html, ~s([data-part="loading"]), "hidden") == nil
    assert TestDOM.text(html, ~s([data-part="loading"])) =~ "Searching countries"
    assert attr(html, ~s([data-part="empty"]), "hidden") == ""
  end

  test "renders the custom loading slot" do
    html =
      render_component(&TestComponent.custom_loading/1, %{options: @options})
      |> TestDOM.parse()

    assert TestDOM.text(html, ~s([data-part="loading"])) =~ "Finding countries"
    assert TestDOM.empty?(html, ~s([data-part="loading"] > svg))
  end

  test "ignores server search without a searchable select" do
    html = render(on_search: "search_countries")

    assert attr(html, root(html), "data-on-search") == nil
  end

  test "marks a custom empty slot so the hook keeps its content" do
    html = render_component(&TestComponent.empty_slot/1, %{}) |> TestDOM.parse()

    assert attr(html, ~s([data-part="empty"]), "data-custom") == ""
    assert attr(html, root(html), "data-empty-message") == "No options"
  end

  test "renders the custom option slot while keeping the option roles" do
    html = render_component(&TestComponent.custom_option/1, %{}) |> TestDOM.parse()

    assert TestDOM.text(html, ~s([data-part="option"])) == "Ada"
    assert attr(html, ~s([data-part="option"]), "role") == "option"
    assert attr(html, ~s([data-part="option"]), "aria-label") == "Ada"
    assert attr(html, ~s([data-part="option"]), "aria-selected") == "false"
  end

  test "renders the empty slot and the default empty message" do
    html = render_component(&TestComponent.empty_slot/1, %{}) |> TestDOM.parse()

    assert TestDOM.text(html, ~s([data-part="empty"])) == "Nothing here"
    refute attr(html, ~s([data-part="empty"]), "hidden")
    assert attr(html, ~s([data-part="content"]), "data-empty") == ""

    html = render(options: [])
    assert TestDOM.text(html, ~s([data-part="empty"])) == "No options"
    assert attr(html, ~s([data-part="content"]), "data-empty") == ""

    html = render()
    refute attr(html, ~s([data-part="content"]), "data-empty")
  end

  test "renders the header and footer slots around the listbox with separators" do
    html = render_component(&TestComponent.header_footer/1, %{}) |> TestDOM.parse()

    assert TestDOM.text(html, ~s([data-part="content"] > [data-part="header"])) == "Recent"
    assert TestDOM.text(html, ~s([data-part="content"] > [data-part="footer"])) == "1 result"

    separators = TestDOM.query(html, ~s([data-part="content"] > [data-part="separator"]))
    assert Enum.count(separators) == 2
    assert attr(html, ~s([data-part="separator"]), "role") == "separator"

    refute TestDOM.empty?(html, ~s([data-part="content"] > [data-part="listbox"]))
  end

  test "shows an unknown selected value as its raw value" do
    html = render(value: "unknown")

    assert attr(html, ~s([data-part="search"]), "value") == "unknown"
    assert attr(html, ~s(input[type="hidden"][data-select-value]), "value") == "unknown"
  end

  test "marks disabled and required state" do
    html = render(disabled: true, required: true, multiple: true, display: "tags", value: ["pt"])

    assert attr(html, root(html), "data-disabled") == ""
    assert attr(html, root(html), "data-required") == ""
    assert attr(html, ~s([data-part="search"]), "disabled") == ""
    assert attr(html, ~s([data-part="search"]), "aria-required") == "true"
    assert attr(html, ~s(input[type="hidden"][data-select-value]), "disabled") == ""
    assert TestDOM.empty?(html, ~s([data-part="chip_remove"]))
  end

  test "maps max_height to the listbox and placement to the root" do
    html = render(max_height: 280, placement: "top")

    assert TestDOM.style_var(html, ~s([data-part="listbox"]), "--fl-select-max-height") == "280px"
    assert attr(html, root(html), "data-placement") == "top"
    assert attr(html, ~s([data-part="content"]), "data-side") == "top"
  end

  test "renders a hidden clear button when clearable and empty" do
    html = render(clearable: true, value: nil)

    assert attr(html, ~s([data-part="clear"]), "aria-label") == "Clear"
    assert attr(html, ~s([data-part="clear"]), "hidden") == ""

    html = render(clearable: true)
    assert attr(html, ~s([data-part="clear"]), "hidden") == nil
  end
end
