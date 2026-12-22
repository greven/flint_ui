defmodule FlintUI.Styled.DatePickerTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:date_picker, ~S'''
      def basic(assigns) do
        ~H"""
        <.date_picker
          id={@id}
          name={@name}
          label={@label}
          value={@value}
          size={@size}
          radius={@radius}
          indicator_position={@indicator_position}
          typeable={@typeable}
        >
          <:footer>Done</:footer>
        </.date_picker>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp defaults(overrides) do
    Map.merge(
      %{
        id: "due",
        name: "due_on",
        label: "Due date",
        value: ~D[2026-12-06],
        size: "md",
        radius: "md",
        indicator_position: "left",
        typeable: false
      },
      Map.new(overrides)
    )
  end

  test "maps size and radius onto the field root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(%{size: "lg", radius: "sm"}))

    assert attr(document, :date_picker, "data-date_picker") == [""]
    assert attr(document, :date_picker, "data-field") == [""]
    assert attr(document, :date_picker, "data-variant") == ["surface"]
    assert attr(document, :date_picker, "data-size") == ["lg"]
    assert attr(document, :date_picker, "data-radius") == ["sm"]
  end

  test "forwards the indicator position through the wrapper", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(%{indicator_position: "right"}))

    assert attr(document, :date_picker, "data-indicator-position") == ["right"]
  end

  test "forwards typeable to the trigger", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(%{typeable: true}))

    assert attr(document, :date_picker, "data-typeable") == [""]
    assert part_attr(document, "trigger", "type") == ["text"]
  end

  test "forwards the footer slot", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(%{}))

    assert LazyHTML.text(part(document, "footer")) |> String.trim() == "Done"
  end
end
