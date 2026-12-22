defmodule FlintUI.Styled.InputTest do
  use FlintUI.StyledCase, async: true

  alias Phoenix.Component

  setup_all do
    wrapper =
      compile_wrapper!(:input, ~S'''
      def basic(assigns) do
        ~H"""
        <.input
          name="email"
          label="Email"
          value={@value}
          type={@type}
          errors={@errors}
          help={@help}
          variant={@variant}
          size={@size}
          radius={@radius}
          class={@class}
        />
        """
      end

      def clearable(assigns) do
        ~H"""
        <.input
          id="search"
          name="search"
          label="Search"
          value="accessibility"
          clearable
          clear_label="Reset search"
        />
        """
      end

      def affixes(assigns) do
        ~H"""
        <.input name="search" label="Search">
          <:outer_prefix class="outer-prefix"><span data-test="outer-prefix">https://</span></:outer_prefix>
          <:inner_prefix class="inner-prefix"><span data-test="inner-prefix">@</span></:inner_prefix>
          <:inner_suffix class="inner-suffix"><span data-test="inner-suffix">.com</span></:inner_suffix>
          <:outer_suffix class="outer-suffix"><span data-test="outer-suffix">Open</span></:outer_suffix>
        </.input>
        """
      end

      def field_input(assigns) do
        ~H"""
        <.input field={@field} type="email" label="Email" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp defaults(overrides \\ %{}) do
    Map.merge(
      %{
        value: nil,
        type: "text",
        errors: [],
        help: nil,
        variant: "surface",
        size: "md",
        radius: "md",
        class: nil
      },
      Map.new(overrides)
    )
  end

  test "maps size, radius, and variant onto the field root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert attr(document, :input, "data-element") == ["input"]
    assert attr(document, :input, "data-input") == [""]
    assert attr(document, :input, "data-field") == [""]
    assert attr(document, :input, "data-variant") == ["surface"]
    assert attr(document, :input, "data-size") == ["md"]
    assert attr(document, :input, "data-radius") == ["md"]
    assert part_attr(document, "box", "data-field-control") == [""]
  end

  test "renders variant, size, and radius values on the root", %{wrapper: wrapper} do
    for variant <- ~w(surface filled outlined) do
      document = render(wrapper, :basic, defaults(variant: variant))
      assert attr(document, :input, "data-variant") == [variant]
    end

    document = render(wrapper, :basic, defaults(size: "lg", radius: "xl"))
    assert attr(document, :input, "data-size") == ["lg"]
    assert attr(document, :input, "data-radius") == ["xl"]
  end

  test "forwards clearable and the clear label", %{wrapper: wrapper} do
    document = render(wrapper, :clearable)

    assert attr(document, :input, "data-clearable") == [""]
    assert attr(document, :input, "phx-hook") == ["FlintUI.Input"]
    assert part_attr(document, "clear", "aria-label") == ["Reset search"]
  end

  test "renders errors and the help parts", %{wrapper: wrapper} do
    document =
      render(wrapper, :basic, defaults(errors: ["is invalid"], help: "Work address"))

    assert part_attr(document, "error", "data-part") == ["error"]
    assert part_attr(document, "help", "data-part") == ["help"]
    assert attr(document, :input, "data-invalid") == [""]
  end

  test "forwards the inner and outer slots", %{wrapper: wrapper} do
    document = render(wrapper, :affixes, %{})

    for part <- ~w(outer_prefix inner_prefix inner_suffix outer_suffix) do
      assert part_attr(document, part, "data-part") == [part]
    end

    assert LazyHTML.text(part(document, "outer_prefix")) |> String.trim() == "https://"
    assert LazyHTML.text(part(document, "inner_prefix")) |> String.trim() == "@"
    assert LazyHTML.text(part(document, "inner_suffix")) |> String.trim() == ".com"
    assert LazyHTML.text(part(document, "outer_suffix")) |> String.trim() == "Open"
  end

  test "forwards field structs to the headless component", %{wrapper: wrapper} do
    form = Component.to_form(%{"email" => "a@b.test"}, as: :user)
    document = render(wrapper, :field_input, %{field: form[:email]})

    assert part_attr(document, "control", "id") == ["user_email"]
    assert part_attr(document, "control", "name") == ["user[email]"]
    assert part_attr(document, "control", "value") == ["a@b.test"]
  end
end
