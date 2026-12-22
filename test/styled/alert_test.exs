defmodule FlintUI.Styled.AlertTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:alert, ~S'''
      def defaults(assigns) do
        ~H"""
        <.alert title="Heads up">Your trial ends in three days.</.alert>
        """
      end

      def intent(assigns) do
        ~H"""
        <.alert intent="danger" title="Failure">We could not save your changes.</.alert>
        """
      end

      def actions(assigns) do
        ~H"""
        <.alert title="Storage almost full">
          You have used 90% of your plan.
          <:actions>
            <button type="button">Upgrade</button>
          </:actions>
        </.alert>
        """
      end

      def closable(assigns) do
        ~H"""
        <.alert id="billing-alert" show_close on_close="dismiss_alert">
          Your trial ends in three days.
        </.alert>
        """
      end

      def layout(assigns) do
        ~H"""
        <.alert orientation="horizontal" spacing="lg" border="none" shadow={false}>
          Body.
        </.alert>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp icon(document) do
    LazyHTML.query(document, ~s([data-element="icon"]))
  end

  test "maps the default treatment onto the data hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :alert, "data-alert") == [""]
    assert attr(document, :alert, "data-variant") == ["soft"]
    assert attr(document, :alert, "data-color") == ["neutral"]
    assert attr(document, :alert, "data-spacing") == ["md"]
    assert attr(document, :alert, "data-shadow") == [""]
    assert attr(document, :alert, "data-border") == ["solid"]
    assert attr(document, :alert, "data-background") == [""]
    assert attr(document, :alert, "data-intent") == []
    assert attr(document, :alert, "data-orientation") == ["vertical"]
    assert attr(document, :alert, "role") == ["status"]
  end

  test "an intent drives the default color, icon, and role", %{wrapper: wrapper} do
    document = render(wrapper, :intent)

    assert attr(document, :alert, "data-intent") == ["danger"]
    assert attr(document, :alert, "data-color") == ["danger"]
    assert attr(document, :alert, "role") == ["alert"]
    assert icon(document) |> LazyHTML.attribute("class") == ["fl-icon-error"]
  end

  test "forwards the actions slot", %{wrapper: wrapper} do
    document = render(wrapper, :actions)

    actions = part(document, "actions")
    assert actions != []
    assert LazyHTML.text(actions) =~ "Upgrade"
  end

  test "renders the close button with its server event", %{wrapper: wrapper} do
    document = render(wrapper, :closable)

    close = part(document, "close")
    assert LazyHTML.tag(close) == ["button"]
    assert LazyHTML.attribute(close, "aria-label") == ["Dismiss"]

    click = LazyHTML.attribute(close, "phx-click") |> List.first()
    assert click =~ "fl:alert:close"
    assert click =~ "dismiss_alert"
  end

  test "maps layout props onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :layout)

    assert attr(document, :alert, "data-orientation") == ["horizontal"]
    assert attr(document, :alert, "data-spacing") == ["lg"]
    assert attr(document, :alert, "data-border") == ["none"]
    assert attr(document, :alert, "data-shadow") == []
  end
end
