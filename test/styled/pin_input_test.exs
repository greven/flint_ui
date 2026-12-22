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
          mask={@mask}
          size={@size}
          radius={@radius}
          color={@color}
          class={@class}
        />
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
        mask: false,
        size: "md",
        radius: "md",
        color: "primary",
        class: nil
      },
      Map.new(overrides)
    )
  end

  test "maps styled props onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert attr(document, :pin_input, "data-pin_input") == [""]
    assert attr(document, :pin_input, "data-field") == [""]
    assert attr(document, :pin_input, "data-variant") == ["surface"]
    assert attr(document, :pin_input, "data-size") == ["md"]
    assert attr(document, :pin_input, "data-radius") == ["md"]
    assert attr(document, :pin_input, "data-color") == ["primary"]
  end

  test "maps size, radius, and color overrides", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", radius: "xl", color: "danger"))

    assert attr(document, :pin_input, "data-size") == ["lg"]
    assert attr(document, :pin_input, "data-radius") == ["xl"]
    assert attr(document, :pin_input, "data-color") == ["danger"]
  end

  test "keeps the root hooks off the cells", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", radius: "xl", color: "danger"))

    assert part_attr(document, "input", "data-size") == []
    assert part_attr(document, "input", "data-radius") == []
    assert part_attr(document, "input", "data-color") == []
  end

  test "writes a raw color to the root CSS input", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(color: "#1D72FE"))

    assert attr(document, :pin_input, "data-color") == []

    assert attr(document, :pin_input, "style") |> Enum.join(" ") =~
             "--fl-pin-input-color: #1D72FE"
  end

  test "forwards mask to the cells", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(mask: true, length: 6))

    assert part_attr(document, "input", "type") == List.duplicate("password", 6)
  end

  test "forwards an aria-label when there is no visible label", %{wrapper: wrapper} do
    document = render(wrapper, :no_label, %{})

    assert attr(document, :pin_input, "aria-label") == ["One-time code"]
    assert Enum.empty?(part(document, "label"))
  end
end
