defmodule FlintUI.Styled.NumberInputTest do
  use FlintUI.StyledCase, async: true

  alias FlintUI.TestDOM

  setup_all do
    wrapper =
      compile_wrapper!(:number_input, ~S'''
      def basic(assigns) do
        ~H"""
        <.number_input
          id="qty"
          name="qty"
          label="Quantity"
          value={@value}
          min={@min}
          max={@max}
          controls={@controls}
          variant={@variant}
          size={@size}
          radius={@radius}
          color={@color}
          prefix={@prefix}
          suffix={@suffix}
          select_on_focus={@select_on_focus}
          allow_negative={@allow_negative}
        />
        """
      end

      def slots(assigns) do
        ~H"""
        <.number_input id="qty" name="qty" label="Quantity">
          <:start class="start-affix">Start</:start>
          <:end class="end-affix">End</:end>
          <:increment_icon><span data-test="increment">Up</span></:increment_icon>
          <:decrement_icon><span data-test="decrement">Down</span></:decrement_icon>
        </.number_input>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp defaults(overrides \\ %{}) do
    Map.merge(
      %{
        value: "2",
        min: 1,
        max: 10,
        controls: "both",
        variant: "surface",
        size: "md",
        radius: "md",
        color: "neutral",
        prefix: nil,
        suffix: nil,
        select_on_focus: false,
        allow_negative: true
      },
      Map.new(overrides)
    )
  end

  test "maps the presentational props onto the field root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert attr(document, :number_input, "data-element") == ["number_input"]
    assert attr(document, :number_input, "data-number_input") == [""]
    assert attr(document, :number_input, "data-field") == [""]
    assert attr(document, :number_input, "data-variant") == ["surface"]
    assert attr(document, :number_input, "data-size") == ["md"]
    assert attr(document, :number_input, "data-radius") == ["md"]
    assert attr(document, :number_input, "data-color") == ["neutral"]
    assert attr(document, :number_input, "data-controls") == ["both"]
    assert part_attr(document, "box", "data-field-control") == [""]
  end

  test "forwards controls, prefix, suffix, and selection props", %{wrapper: wrapper} do
    document =
      render(
        wrapper,
        :basic,
        defaults(%{
          controls: "end",
          prefix: "$",
          suffix: "kg",
          select_on_focus: true,
          allow_negative: false
        })
      )

    assert attr(document, :number_input, "data-controls") == ["end"]
    assert attr(document, :number_input, "data-select-on-focus") == [""]
    assert attr(document, :number_input, "data-allow-negative") == []
    assert TestDOM.text(document, ~s([data-part="prefix"])) == "$"
    assert TestDOM.text(document, ~s([data-part="suffix"])) == "kg"
  end

  test "forwards affix slots and custom icons", %{wrapper: wrapper} do
    document = render(wrapper, :slots, %{})

    assert TestDOM.attr(document, ~s([data-part="start"]), "class") == "start-affix"
    assert TestDOM.attr(document, ~s([data-part="end"]), "class") == "end-affix"
    assert TestDOM.text(document, ~s([data-part="increment"])) == "Up"
    assert TestDOM.text(document, ~s([data-part="decrement"])) == "Down"
  end
end
