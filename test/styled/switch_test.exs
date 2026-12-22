defmodule FlintUI.Styled.SwitchTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:switch, ~S'''
      def basic(assigns) do
        ~H"""
        <.switch name="notifications" label="Enable notifications" />
        """
      end

      def customized(assigns) do
        ~H"""
        <.switch
          name="notifications"
          label="Enable notifications"
          size="lg"
          control_position="end"
          color="success"
        />
        """
      end

      def raw_color(assigns) do
        ~H"""
        <.switch name="notifications" label="Notifications" color="#1D72FE" />
        """
      end

      def state_labels(assigns) do
        ~H"""
        <.switch name="wifi" label="Wi-Fi" checked>
          <:on>ON</:on>
          <:off>OFF</:off>
        </.switch>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default hooks on the root", %{wrapper: wrapper} do
    document = render(wrapper, :basic)

    assert attr(document, :switch, "data-switch") == [""]
    assert attr(document, :switch, "data-size") == ["md"]
    assert attr(document, :switch, "data-control-position") == ["start"]
    assert attr(document, :switch, "data-color") == ["primary"]
  end

  test "maps size, control_position, and color onto the root", %{wrapper: wrapper} do
    document = render(wrapper, :customized)

    assert attr(document, :switch, "data-size") == ["lg"]
    assert attr(document, :switch, "data-control-position") == ["end"]
    assert attr(document, :switch, "data-color") == ["success"]
  end

  test "writes a raw color to the root style instead of a data hook", %{wrapper: wrapper} do
    document = render(wrapper, :raw_color)

    assert attr(document, :switch, "data-color") == []

    assert style_vars(document, ~s([data-element="switch"]))["--fl-switch-color"] == "#1D72FE"
  end

  test "renders the native control with role=switch", %{wrapper: wrapper} do
    document = render(wrapper, :basic)

    assert part_attr(document, "control", "role") == ["switch"]
    assert part_attr(document, "control", "type") == ["checkbox"]
  end

  test "forwards the on and off slots into the track", %{wrapper: wrapper} do
    document = render(wrapper, :state_labels)

    assert FlintUI.TestDOM.text(document, ~s([data-part="on-state"])) == "ON"
    assert FlintUI.TestDOM.text(document, ~s([data-part="off-state"])) == "OFF"
    assert part_attr(document, "on-state", "aria-hidden") == ["true"]
    assert part_attr(document, "off-state", "aria-hidden") == ["true"]
  end
end
