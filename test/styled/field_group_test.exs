defmodule FlintUI.Styled.FieldGroupTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:field_group, ~S'''
      def defaults(assigns) do
        ~H"""
        <.field_group class="extra" data-role="test">
          <div data-test="field">Email</div>
          <div data-test="field">Password</div>
        </.field_group>
        """
      end

      def legend(assigns) do
        ~H"""
        <.field_group id="account" legend="Account" description="Your account details." gap="xl">
          <div data-test="field">Email</div>
        </.field_group>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the group hooks, default gap, and children", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :field_group)) == ["div"]
    assert attr(document, :field_group, "data-field_group") == [""]
    assert attr(document, :field_group, "data-gap") == ["lg"]
    assert attr(document, :field_group, "class") == ["extra"]
    assert attr(document, :field_group, "data-role") == ["test"]

    assert root(document, :field_group) |> LazyHTML.query(~s([data-test="field"])) |> Enum.count() ==
             2
  end

  test "maps the gap and forwards the legend", %{wrapper: wrapper} do
    document = render(wrapper, :legend)

    assert LazyHTML.tag(root(document, :field_group)) == ["fieldset"]
    assert attr(document, :field_group, "data-gap") == ["xl"]
    assert part(document, "legend") |> LazyHTML.text() == "Account"

    assert part(document, "description") |> LazyHTML.text() == "Your account details."
    assert attr(document, :field_group, "aria-describedby") == ["account-description"]
  end
end
