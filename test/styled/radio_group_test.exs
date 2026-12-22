defmodule FlintUI.Styled.RadioGroupTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:radio_group, ~S'''
      def defaults(assigns) do
        ~H"""
        <.radio_group name="plan" label="Plan" value="pro">
          <:radio value="free" label="Free" />
          <:radio value="pro" label="Pro" />
          <:radio value="team" label="Team" disabled />
        </.radio_group>
        """
      end

      def customized(assigns) do
        ~H"""
        <.radio_group
          name="plan"
          label="Plan"
          orientation="horizontal"
          variant="card"
          size="lg"
          radius="xl"
          control_position="end"
        >
          <:radio value="free" label="Free" />
          <:radio value="pro" label="Pro" />
        </.radio_group>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default hooks on the group root", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :radio_group, "data-radio_group") == [""]
    assert attr(document, :radio_group, "data-orientation") == ["vertical"]
    assert attr(document, :radio_group, "data-variant") == ["simple"]
  end

  test "maps orientation and variant onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :customized)

    assert attr(document, :radio_group, "data-orientation") == ["horizontal"]
    assert attr(document, :radio_group, "data-variant") == ["card"]
  end

  test "forwards variant, size, radius, and control_position to every radio", %{wrapper: wrapper} do
    document = render(wrapper, :customized)
    radios = LazyHTML.query(document, ~s([data-element="radio"]))

    assert Enum.count(radios) == 2

    for radio <- radios do
      assert LazyHTML.attribute(radio, "data-radio") == [""]
      assert LazyHTML.attribute(radio, "data-variant") == ["card"]
      assert LazyHTML.attribute(radio, "data-size") == ["lg"]
      assert LazyHTML.attribute(radio, "data-radius") == ["xl"]
      assert LazyHTML.attribute(radio, "data-control-position") == ["end"]
    end
  end

  test "checks the option matching the group value", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    checked = LazyHTML.query(document, ~s([data-part="control"][checked]))
    assert LazyHTML.attribute(checked, "value") == ["pro"]
  end
end
