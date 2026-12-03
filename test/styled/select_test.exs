defmodule FlintUI.Styled.SelectTest do
  use FlintUI.StyledCase, async: true

  alias FlintUI.TestDOM

  setup_all do
    wrapper =
      compile_wrapper!(:select, ~S'''
      def defaults(assigns) do
        ~H"""
        <.select
          id="tags"
          name="tags"
          label="Tags"
          options={[%{value: "a", label: "A"}, %{value: "b", label: "B"}]}
          value={["a"]}
          multiple
        />
        """
      end

      def configured(assigns) do
        ~H"""
        <.select
          id="country"
          name="country"
          label="Country"
          hint="Pick one"
          options={[%{value: "pt", label: "Portugal"}]}
          value="pt"
          size="lg"
          radius="xl"
          max_height={280}
          searchable
          search_mode="popup"
          search_label="Find country"
          clearable
          class="extra"
          data-role="test"
        />
        """
      end

      def custom_tag(assigns) do
        ~H"""
        <.select
          id="tags"
          name="tags"
          label="Tags"
          options={[%{value: "a", label: "A"}]}
          value={["a"]}
          multiple
          display="tags"
          tag_overflow="collapse"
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
        >
          <:toggle :let={toggle}>
            <span data-test="custom-toggle">{toggle.label}</span>
          </:toggle>
        </.select>
        """
      end

      def custom(assigns) do
        ~H"""
        <.select id="member" name="member" label="Member" options={[%{value: "ada", label: "Ada"}]}>
          <:option :let={option}>
            <span data-test="custom-option">{option.label}</span>
          </:option>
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

      def server(assigns) do
        ~H"""
        <.select
          id="country"
          name="country"
          label="Country"
          options={[%{value: "pt", label: "Portugal"}]}
          searchable
          on_search="search_countries"
          search_debounce={500}
          loading
          loading_message="Searching countries"
          empty_message="No countries found for %{query}."
        >
          <:loading_indicator><span data-test="loading">Finding countries</span></:loading_indicator>
        </.select>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "adds the select and field hooks and the size and radius props", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :select, "data-select") == [""]
    assert attr(document, :select, "data-field") == [""]
    assert attr(document, :select, "data-size") == ["md"]
    assert attr(document, :select, "data-radius") == ["md"]
    assert attr(document, :select, "data-element") == ["select"]
    assert attr(document, :select, "data-multiple") == [""]
    assert attr(document, :select, "data-display") == ["text"]
  end

  test "forwards configured attributes, class, and rest", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    assert attr(document, :select, "data-size") == ["lg"]
    assert attr(document, :select, "data-radius") == ["xl"]
    assert attr(document, :select, "data-searchable") == [""]
    assert attr(document, :select, "data-search-mode") == ["popup"]
    assert attr(document, :select, "data-clearable") == [""]
    assert attr(document, :select, "class") == ["extra"]
    assert attr(document, :select, "data-role") == ["test"]
    assert attr(document, :select, "data-name") == ["country"]

    assert TestDOM.style_var(document, ~s([data-part="listbox"]), "--fl-select-max-height") ==
             "280px"

    assert part_attr(document, "popup_search", "aria-label") == ["Find country"]
  end

  test "forwards the tag slot and tag overflow mode", %{wrapper: wrapper} do
    document = render(wrapper, :custom_tag)

    assert TestDOM.text(document, ~s([data-part="chip"])) =~ "A!"
    assert attr(document, :select, "data-tag-overflow") == ["collapse"]
    assert LazyHTML.query(document, "template[data-select-tag-template]") |> Enum.count() == 1
    assert LazyHTML.query(document, ~s([data-part="chip_overflow"])) |> Enum.count() == 1
  end

  test "forwards the toggle slot", %{wrapper: wrapper} do
    document = render(wrapper, :custom_toggle)

    assert TestDOM.text(
             document,
             ~s([data-part="toggle_label_item"][data-selected] [data-test="custom-toggle"])
           ) == "Grace"

    assert part_attr(document, "control", "data-custom-toggle") == [""]
    refute part_attr(document, "control", "data-field-control") == [""]
  end

  test "forwards the option and empty slots", %{wrapper: wrapper} do
    document = render(wrapper, :custom)

    assert TestDOM.text(document, ~s([data-part="option"])) == "Ada"
    assert attr(document, :select, "data-element") == ["select"]
    assert TestDOM.text(document, ~s([data-part="empty"])) == "Nothing here"
  end

  test "forwards server search options and the loading slot", %{wrapper: wrapper} do
    document = render(wrapper, :server)

    assert attr(document, :select, "data-on-search") == ["search_countries"]
    assert attr(document, :select, "data-search-debounce") == ["500"]
    assert attr(document, :select, "data-loading") == [""]
    assert attr(document, :select, "data-empty-message") == ["No countries found for %{query}."]
    assert part_attr(document, "listbox", "aria-busy") == ["true"]
    assert TestDOM.text(document, ~s([data-part="loading"])) =~ "Finding countries"
  end

  test "forwards the header and footer slots", %{wrapper: wrapper} do
    document = render(wrapper, :header_footer)

    assert TestDOM.text(document, ~s([data-part="header"])) == "Recent"
    assert TestDOM.text(document, ~s([data-part="footer"])) == "1 result"
    assert LazyHTML.query(document, ~s([data-part="separator"])) |> Enum.count() == 2
  end
end
