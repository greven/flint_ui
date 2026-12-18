defmodule FlintUI.Styled.SelectTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:select, ~S'''
      def affixes(assigns) do
        ~H"""
        <.select
          id="country"
          name="country"
          label="Country"
          options={[%{value: "pt", label: "Portugal"}]}
          value="pt"
        >
          <:inner_prefix class="fl-text-muted"><span data-test="inner-prefix">@</span></:inner_prefix>
          <:inner_suffix class="fl-text-muted"><span data-test="inner-suffix">USD</span></:inner_suffix>
          <:outer_prefix class="fl-px-sm"><span data-test="outer-prefix">https://</span></:outer_prefix>
          <:outer_suffix class="fl-px-sm"><span data-test="outer-suffix">.com</span></:outer_suffix>
        </.select>
        """
      end

      def toggle_label(assigns) do
        ~H"""
        <.select
          id="user"
          name="user"
          label="User"
          options={[%{value: "ada", label: "Ada Lovelace"}]}
          value="ada"
        >
          <:toggle_label :let={toggle}>
            <span data-test="toggle-label">{toggle.label}</span>
          </:toggle_label>
        </.select>
        """
      end

      def defaults(assigns) do
        ~H"""
        <.select
          id="country"
          name="country"
          label="Country"
          options={[%{value: "pt", label: "Portugal"}]}
          value="pt"
        />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "forwards affix slots and their wrapper classes", %{wrapper: wrapper} do
    document = render(wrapper, :affixes)

    assert count_part(document, "inner_prefix") == 1
    assert count_part(document, "inner_suffix") == 1
    assert count_part(document, "outer_prefix") == 1
    assert count_part(document, "outer_suffix") == 1

    assert part_attr(document, "inner_prefix", "class") == ["fl-text-muted"]
    assert part_attr(document, "inner_suffix", "class") == ["fl-text-muted"]
    assert part_attr(document, "outer_prefix", "class") == ["fl-px-sm"]
    assert part_attr(document, "outer_suffix", "class") == ["fl-px-sm"]
    assert FlintUI.TestDOM.count(document, ~s([data-part="indicator"])) == 0
  end

  test "forwards the toggle_label slot", %{wrapper: wrapper} do
    document = render(wrapper, :toggle_label)

    assert FlintUI.TestDOM.text(document, ~s([data-part="toggle_label_item"][data-selected])) ==
             "Ada Lovelace"

    assert attr(document, :select, "data-toggle-label") == [""]
  end

  test "keeps the default select free of affix wrappers", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert count_part(document, "outer_prefix") == 0
    assert count_part(document, "outer_suffix") == 0
    assert count_part(document, "inner_prefix") == 0
    assert count_part(document, "inner_suffix") == 0
    assert count_part(document, "indicator") == 1
  end
end
