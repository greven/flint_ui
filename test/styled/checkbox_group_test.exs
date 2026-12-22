defmodule FlintUI.Styled.CheckboxGroupTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:checkbox_group, ~S'''
      def defaults(assigns) do
        ~H"""
        <.checkbox_group name="languages" label="Programming languages">
          <:checkbox value="elixir" label="Elixir" />
          <:checkbox value="rust" label="Rust" />
        </.checkbox_group>
        """
      end

      def styled(assigns) do
        ~H"""
        <.checkbox_group
          name="languages"
          label="Programming languages"
          orientation="horizontal"
          variant="card"
          size="lg"
          radius="xl"
          control_position="end"
        >
          <:checkbox value="elixir" label="Elixir" />
          <:checkbox value="rust" label="Rust" />
        </.checkbox_group>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps orientation and variant onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :checkbox_group, "data-checkbox_group") == [""]
    assert attr(document, :checkbox_group, "data-orientation") == ["vertical"]
    assert attr(document, :checkbox_group, "data-variant") == ["simple"]
  end

  test "maps styled prop overrides onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :styled)

    assert attr(document, :checkbox_group, "data-orientation") == ["horizontal"]
    assert attr(document, :checkbox_group, "data-variant") == ["card"]
  end

  test "forwards variant, size, radius, and control_position to every checkbox", %{
    wrapper: wrapper
  } do
    document = render(wrapper, :styled)

    roots = LazyHTML.query(document, ~s([data-element="checkbox"][data-checkbox]))
    assert Enum.count(roots) == 2

    for root <- roots do
      assert LazyHTML.attribute(root, "data-variant") == ["card"]
      assert LazyHTML.attribute(root, "data-size") == ["lg"]
      assert LazyHTML.attribute(root, "data-radius") == ["xl"]
      assert LazyHTML.attribute(root, "data-control-position") == ["end"]
    end
  end
end
