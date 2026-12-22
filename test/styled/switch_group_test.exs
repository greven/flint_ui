defmodule FlintUI.Styled.SwitchGroupTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:switch_group, ~S'''
      def defaults(assigns) do
        ~H"""
        <.switch_group label="Notifications">
          <:switch name="email" label="Email" checked />
          <:switch name="sms" label="SMS" />
        </.switch_group>
        """
      end

      def customized(assigns) do
        ~H"""
        <.switch_group
          label="Notifications"
          orientation="horizontal"
          size="lg"
          color="success"
          control_position="end"
        >
          <:switch name="email" label="Email" />
          <:switch name="sms" label="SMS" />
        </.switch_group>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default hooks on the group root", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :switch_group, "data-switch_group") == [""]
    assert attr(document, :switch_group, "data-orientation") == ["vertical"]
  end

  test "maps orientation onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :customized)

    assert attr(document, :switch_group, "data-orientation") == ["horizontal"]
  end

  test "forwards size, color, and control_position to every switch", %{wrapper: wrapper} do
    document = render(wrapper, :customized)
    switches = LazyHTML.query(document, ~s([data-element="switch"]))

    assert Enum.count(switches) == 2

    for switch <- switches do
      assert LazyHTML.attribute(switch, "data-switch") == [""]
      assert LazyHTML.attribute(switch, "data-size") == ["lg"]
      assert LazyHTML.attribute(switch, "data-color") == ["success"]
      assert LazyHTML.attribute(switch, "data-control-position") == ["end"]
    end
  end

  test "renders each switch as an independent control", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    controls = LazyHTML.query(document, ~s([data-element="switch"] [data-part="control"]))

    assert LazyHTML.attribute(controls, "name") == ["email", "sms"]
    assert LazyHTML.attribute(controls, "role") == ["switch", "switch"]
  end
end
