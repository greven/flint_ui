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

      def between(assigns) do
        ~H"""
        <.card footer_layout="between">
          <:title>Savings</:title>
          <:footer_actions>
            <button data-test="cancel">Cancel</button>
            <button data-test="create">Create Goal</button>
          </:footer_actions>
          <p>Body</p>
        </.card>
        """
      end

      def title_after_description(assigns) do
        ~H"""
        <.card title_position="end">
          <:title>Savings</:title>
          <:description>Updated just now</:description>
        </.card>
        """
      end

      def section_overrides(assigns) do
        ~H"""
        <.card>
          <:section padded={false} divided={false}>Media</:section>
          <:section>Detail</:section>
        </.card>
        """
      end

      def flat(assigns) do
        ~H"""
        <.card depth={false}>
          <:title>Savings</:title>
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

  test "maps footer_layout=\"between\" onto the root hook", %{wrapper: wrapper} do
    document = render(wrapper, :between)

    assert attr(document, :card, "data-footer-layout") == ["between"]
  end

  test "draws depth by default and flattens it with depth={false}", %{wrapper: wrapper} do
    assert render(wrapper, :defaults) |> attr(:card, "data-depth") == [""]
    assert render(wrapper, :flat) |> attr(:card, "data-depth") == []
  end

  test "forwards title_position to the headless card", %{wrapper: wrapper} do
    document = render(wrapper, :title_after_description)

    assert attr(document, :card, "data-title-position") == ["end"]

    assert document
           |> LazyHTML.query(~s([data-part="header"] > [data-part]))
           |> LazyHTML.attribute("data-part") == ["description", "title"]
  end

  test "forwards section padded and divided overrides", %{wrapper: wrapper} do
    document = render(wrapper, :section_overrides)

    assert document
           |> LazyHTML.query(~s([data-part="section"]))
           |> Enum.map(fn section ->
             {LazyHTML.attribute(section, "data-padded"),
              LazyHTML.attribute(section, "data-divided")}
           end) == [
             {[], ["false"]},
             {[""], []}
           ]
  end
end
