defmodule FlintUI.Styled.KnownDateTest do
  use FlintUI.StyledCase, async: true

  alias Phoenix.Component

  setup_all do
    wrapper =
      compile_wrapper!(:known_date, ~S'''
      def basic(assigns) do
        ~H"""
        <.known_date
          id="dob"
          name="date_of_birth"
          label="Date of birth"
          description={@description}
          help={@help}
          value={@value}
          locale={@locale}
          errors={@errors}
          size={@size}
          radius={@radius}
          class={@class}
        />
        """
      end

      def field_date(assigns) do
        ~H"""
        <.known_date field={@field} label="Date of birth" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp defaults(overrides \\ %{}) do
    Map.merge(
      %{
        description: nil,
        help: nil,
        value: "2007-03-27",
        locale: nil,
        errors: [],
        size: "md",
        radius: "md",
        class: nil
      },
      Map.new(overrides)
    )
  end

  test "maps its props onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert attr(document, :known_date, "data-element") == ["known_date"]
    assert attr(document, :known_date, "data-known_date") == [""]
    assert attr(document, :known_date, "data-field") == [""]
    assert attr(document, :known_date, "data-variant") == ["surface"]
    assert attr(document, :known_date, "data-size") == ["md"]
    assert attr(document, :known_date, "data-radius") == ["md"]
  end

  test "forwards the value and locale to the headless component", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(locale: "en-US"))

    assert attr(document, :known_date, "data-order") == ["mdy"]
    assert part_attr(document, "value", "value") == ["2007-03-27"]
    assert part_attr(document, "value", "name") == ["date_of_birth"]
  end

  test "forwards field structs", %{wrapper: wrapper} do
    form = Component.to_form(%{"date_of_birth" => "2007-03-27"}, as: :user)
    document = render(wrapper, :field_date, %{field: form[:date_of_birth]})

    assert attr(document, :known_date, "id") == ["user_date_of_birth"]
    assert part_attr(document, "value", "name") == ["user[date_of_birth]"]
  end

  test "renders the description, help, and errors", %{wrapper: wrapper} do
    document =
      render(
        wrapper,
        :basic,
        defaults(
          description: "As printed on the passport.",
          help: "For example, 27 3 2007",
          errors: ["is invalid"]
        )
      )

    assert LazyHTML.text(part(document, "description")) |> String.trim() ==
             "As printed on the passport."

    assert LazyHTML.text(part(document, "help")) |> String.trim() == "For example, 27 3 2007"
    assert count_part(document, "error") == 1
    assert attr(document, :known_date, "data-invalid") == [""]
  end
end
