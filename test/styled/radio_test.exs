defmodule FlintUI.Styled.RadioTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:radio, ~S'''
      def basic(assigns) do
        ~H"""
        <.radio name="plan" value="pro" label="Pro" />
        """
      end

      def customized(assigns) do
        ~H"""
        <.radio
          name="plan"
          value="pro"
          label="Pro"
          variant="card"
          size="lg"
          radius="xl"
          control_position="end"
          color="success"
        />
        """
      end

      def raw_color(assigns) do
        ~H"""
        <.radio name="plan" value="pro" label="Pro" color="#1D72FE" />
        """
      end

      def custom_content(assigns) do
        ~H"""
        <.radio name="plan" value="pro" label="Ignored">
          <strong data-test="custom">Custom label</strong>
        </.radio>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default hooks on the root", %{wrapper: wrapper} do
    document = render(wrapper, :basic)

    assert attr(document, :radio, "data-radio") == [""]
    assert attr(document, :radio, "data-variant") == ["simple"]
    assert attr(document, :radio, "data-size") == ["md"]
    assert attr(document, :radio, "data-radius") == ["sm"]
    assert attr(document, :radio, "data-control-position") == ["start"]
    assert attr(document, :radio, "data-color") == ["primary"]
  end

  test "maps variant, size, radius, control_position, and color onto the root", %{
    wrapper: wrapper
  } do
    document = render(wrapper, :customized)

    assert attr(document, :radio, "data-variant") == ["card"]
    assert attr(document, :radio, "data-size") == ["lg"]
    assert attr(document, :radio, "data-radius") == ["xl"]
    assert attr(document, :radio, "data-control-position") == ["end"]
    assert attr(document, :radio, "data-color") == ["success"]
  end

  test "writes a raw color to the root style instead of a data hook", %{wrapper: wrapper} do
    document = render(wrapper, :raw_color)

    assert attr(document, :radio, "data-color") == []

    assert style_vars(document, ~s([data-element="radio"]))["--fl-radio-color"] == "#1D72FE"
  end

  test "custom inner content replaces the label", %{wrapper: wrapper} do
    document = render(wrapper, :custom_content)

    assert FlintUI.TestDOM.count(document, ~s([data-test="custom"])) == 1
    assert FlintUI.TestDOM.text(document, ~s([data-part="label_text"])) =~ "Custom label"
  end
end
