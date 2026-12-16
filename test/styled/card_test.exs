defmodule FlintUI.Styled.CardTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:card, ~S'''
      def defaults(assigns) do
        ~H"""
        <.card>
          <:title>Savings</:title>
          <:footer_actions>
            <button data-test="cancel">Cancel</button>
            <button data-test="create">Create Goal</button>
          </:footer_actions>
          <p>Body</p>
        </.card>
        """
      end

      def stacked(assigns) do
        ~H"""
        <.card footer_layout="stack">
          <:title>Savings</:title>
          <:footer_actions>
            <button data-test="cancel">Cancel</button>
            <button data-test="create">Create Goal</button>
          </:footer_actions>
          <p>Body</p>
        </.card>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "defaults the footer layout to inline", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :card, "data-footer-layout") == ["inline"]
    assert part(document, "footer-actions") |> LazyHTML.query("button") |> Enum.count() == 2
  end

  test "maps footer_layout=\"stack\" onto the root hook", %{wrapper: wrapper} do
    document = render(wrapper, :stacked)

    assert attr(document, :card, "data-footer-layout") == ["stack"]

    assert part(document, "footer-actions")
           |> LazyHTML.query("button")
           |> LazyHTML.attribute("data-test") == ["cancel", "create"]
  end
end
