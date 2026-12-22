defmodule FlintUI.Styled.CheckboxTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:checkbox, ~S'''
      def defaults(assigns) do
        ~H"""
        <.checkbox name="notifications" label="Enable notifications" />
        """
      end

      def styled(assigns) do
        ~H"""
        <.checkbox
          name="notifications"
          label="Enable notifications"
          variant="card"
          size="lg"
          radius="xl"
          control_position="end"
          color="danger"
        />
        """
      end

      def raw_color(assigns) do
        ~H"""
        <.checkbox name="notifications" label="Enable notifications" color="#1D72FE" />
        """
      end

      def custom_content(assigns) do
        ~H"""
        <.checkbox name="terms" label="Ignored">
          <strong data-test="custom">Custom label</strong>
        </.checkbox>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default styled props onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :checkbox, "data-checkbox") == [""]
    assert attr(document, :checkbox, "data-variant") == ["simple"]
    assert attr(document, :checkbox, "data-size") == ["md"]
    assert attr(document, :checkbox, "data-radius") == ["sm"]
    assert attr(document, :checkbox, "data-control-position") == ["start"]
    assert attr(document, :checkbox, "data-color") == ["primary"]
  end

  test "maps styled prop overrides onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :styled)

    assert attr(document, :checkbox, "data-variant") == ["card"]
    assert attr(document, :checkbox, "data-size") == ["lg"]
    assert attr(document, :checkbox, "data-radius") == ["xl"]
    assert attr(document, :checkbox, "data-control-position") == ["end"]
    assert attr(document, :checkbox, "data-color") == ["danger"]
  end

  test "writes a raw color to the CSS inputs instead of the data hook", %{wrapper: wrapper} do
    document = render(wrapper, :raw_color)

    assert attr(document, :checkbox, "data-color") == []
    assert style_var(document, ~s([data-element="checkbox"]), "--fl-checkbox-color") == "#1D72FE"
  end

  test "the inner block replaces the label content", %{wrapper: wrapper} do
    document = render(wrapper, :custom_content)

    assert FlintUI.TestDOM.count(document, ~s([data-test="custom"])) == 1
    assert part(document, "label") |> LazyHTML.text() =~ "Custom label"
    refute part(document, "label") |> LazyHTML.text() =~ "Ignored"
  end
end
