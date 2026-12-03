defmodule FlintUI.Styled.PinInputTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:pin_input, ~S'''
      def basic(assigns) do
        ~H"""
        <.pin_input
          id="otp"
          name="code"
          label="Verification code"
          value={@value}
          length={@length}
          type={@type}
          pattern={@pattern}
          mask={@mask}
          one_time_code={@one_time_code}
          description={@description}
          errors={@errors}
          size={@size}
          radius={@radius}
          color={@color}
          class={@class}
        />
        """
      end

      def field_pin(assigns) do
        ~H"""
        <.pin_input field={@field} label="Verification code" length={6} />
        """
      end

      def no_label(assigns) do
        ~H"""
        <.pin_input id="otp" name="code" aria-label="One-time code" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp defaults(overrides \\ %{}) do
    Map.merge(
      %{
        value: nil,
        length: 4,
        type: "alphanumeric",
        pattern: nil,
        mask: false,
        one_time_code: false,
        description: nil,
        errors: [],
        size: "md",
        radius: "md",
        color: "primary",
        class: nil
      },
      Map.new(overrides)
    )
  end

  test "maps its props onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert attr(document, :pin_input, "data-element") == ["pin_input"]
    assert attr(document, :pin_input, "data-pin_input") == [""]
    assert attr(document, :pin_input, "data-field") == [""]
    assert attr(document, :pin_input, "data-size") == ["md"]
    assert attr(document, :pin_input, "data-radius") == ["md"]
    assert attr(document, :pin_input, "data-color") == ["primary"]
  end

  test "renders every size, radius, and color role", %{wrapper: wrapper} do
    for size <- ~w(xs sm md lg xl),
        radius <- ~w(none xs sm md lg xl),
        color <- ~w(neutral info success warning danger primary secondary) do
      document = render(wrapper, :basic, defaults(size: size, radius: radius, color: color))

      assert attr(document, :pin_input, "data-size") == [size]
      assert attr(document, :pin_input, "data-radius") == [radius]
      assert attr(document, :pin_input, "data-color") == [color]
    end
  end

  test "keeps the root hooks off the cells", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", radius: "xl", color: "danger"))

    assert part_attr(document, "input", "data-part") == ["input", "input", "input", "input"]
    assert part_attr(document, "input", "data-size") == []
    assert part_attr(document, "input", "data-radius") == []
    assert part_attr(document, "input", "data-color") == []
    assert part_attr(document, "input", "data-field-control") == ["", "", "", ""]
  end

  test "forwards the caller class to the group root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(class: "code-entry"))

    assert attr(document, :pin_input, "class") == ["code-entry"]
    assert part_attr(document, "input", "class") == []
  end

  test "writes a raw color to the root input", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(color: "#1D72FE"))

    assert attr(document, :pin_input, "data-color") == []

    assert attr(document, :pin_input, "style") |> Enum.join(" ") =~
             "--fl-pin-input-color: #1D72FE"
  end

  test "forwards a field struct and its errors", %{wrapper: wrapper} do
    form =
      Phoenix.Component.to_form(%{"code" => "123"},
        as: :user,
        errors: [code: {"is invalid", []}]
      )

    document = render(wrapper, :field_pin, %{field: form[:code]})

    assert attr(document, :pin_input, "data-invalid") == [""]
    assert part_attr(document, "hidden_input", "name") == ["user[code]"]
    assert LazyHTML.text(part(document, "error")) |> String.trim() == "is invalid"
    assert Enum.count(LazyHTML.query(document, ~s([data-part="input"]))) == 6
  end

  test "renders a description and the optional states", %{wrapper: wrapper} do
    document =
      render(
        wrapper,
        :basic,
        defaults(
          description: "We texted you a six-digit code.",
          mask: true,
          one_time_code: true,
          length: 6
        )
      )

    assert LazyHTML.text(part(document, "description")) |> String.trim() ==
             "We texted you a six-digit code."

    assert part_attr(document, "input", "type") == [
             "password",
             "password",
             "password",
             "password",
             "password",
             "password"
           ]

    assert part_attr(document, "input", "autocomplete") == List.duplicate("one-time-code", 6)
  end

  test "forwards an aria-label when there is no visible label", %{wrapper: wrapper} do
    document = render(wrapper, :no_label, %{})

    assert attr(document, :pin_input, "aria-label") == ["One-time code"]
    assert Enum.empty?(part(document, "label"))
  end
end
