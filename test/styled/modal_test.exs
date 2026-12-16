defmodule FlintUI.Styled.ModalTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:modal, ~S'''
      def stacked(assigns) do
        ~H"""
        <.modal id="goal-modal" footer_layout="stack">
          <:title>Set a new milestone</:title>
          <:footer>
            <button data-test="cancel">Cancel</button>
            <button data-test="create">Create Goal</button>
          </:footer>
          <p>Body</p>
        </.modal>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "forwards footer_layout to the nested card", %{wrapper: wrapper} do
    document = render(wrapper, :stacked)

    assert attr(document, :card, "data-footer-layout") == ["stack"]
    assert part(document, "footer-actions") |> LazyHTML.query("button") |> Enum.count() == 2
  end
end
