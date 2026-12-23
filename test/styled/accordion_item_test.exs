defmodule FlintUI.Styled.AccordionItemTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:accordion_item, ~S'''
      def defaults(assigns) do
        ~H"""
        <FlintUI.Base.accordion id="faq">
          <.accordion_item id="one" label="One">
            <:panel>Body</:panel>
          </.accordion_item>
        </FlintUI.Base.accordion>
        """
      end

      def configured(assigns) do
        ~H"""
        <FlintUI.Base.accordion id="faq">
          <.accordion_item id="one" label="Fallback" expanded disabled heading="h2">
            <:header>Custom</:header>
            <:indicator><span>+</span></:indicator>
            <:panel>Body</:panel>
          </.accordion_item>
        </FlintUI.Base.accordion>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "adds the styled marker and forwards the item state", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :accordion_item, "data-accordion_item") == [""]
    assert attr(document, :accordion_item, "data-state") == ["closed"]
    assert part_attr(document, "trigger", "data-part") == ["trigger"]
    assert part_attr(document, "panel", "data-part") == ["panel"]
  end

  test "forwards expanded, disabled, heading, and custom slots", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    assert attr(document, :accordion_item, "data-state") == ["open"]
    assert attr(document, :accordion_item, "data-disabled") == [""]
    assert document |> part("heading") |> LazyHTML.tag() == ["h2"]

    trigger_text = document |> part("trigger") |> LazyHTML.text()
    assert trigger_text =~ "Custom"
    assert document |> part("indicator") |> LazyHTML.text() |> String.trim() == "+"
  end
end
