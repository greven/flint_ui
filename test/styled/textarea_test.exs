defmodule FlintUI.Styled.TextareaTest do
  use FlintUI.StyledCase, async: true

  alias Phoenix.Component

  setup_all do
    wrapper =
      compile_wrapper!(:textarea, ~S'''
      def basic(assigns) do
        ~H"""
        <.textarea
          id="bio"
          name="bio"
          label="Bio"
          value="Hello"
          rows="4"
          placeholder="Tell us about yourself"
          size={@size}
          radius={@radius}
          resize={@resize}
          class={@class}
        />
        """
      end

      def autogrow(assigns) do
        ~H"""
        <.textarea
          name="message"
          label="Message"
          autogrow={@autogrow}
          min_rows={@min_rows}
          max_rows={@max_rows}
        />
        """
      end

      def field_textarea(assigns) do
        ~H"""
        <.textarea field={@field} label="Bio" rows="6" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp defaults(overrides \\ %{}) do
    Map.merge(
      %{
        size: "md",
        radius: "md",
        resize: "vertical",
        class: nil
      },
      Map.new(overrides)
    )
  end

  test "maps styled props onto the field root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert attr(document, :textarea, "data-textarea") == [""]
    assert attr(document, :textarea, "data-field") == [""]
    assert attr(document, :textarea, "data-variant") == ["surface"]
    assert attr(document, :textarea, "data-size") == ["md"]
    assert attr(document, :textarea, "data-radius") == ["md"]
    assert attr(document, :textarea, "data-resize") == ["vertical"]
  end

  test "maps size, radius, and resize overrides", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", radius: "xl", resize: "both"))

    assert attr(document, :textarea, "data-size") == ["lg"]
    assert attr(document, :textarea, "data-radius") == ["xl"]
    assert attr(document, :textarea, "data-resize") == ["both"]
  end

  test "forwards native attributes to the control", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert part_attr(document, "control", "rows") == ["4"]
    assert part_attr(document, "control", "placeholder") == ["Tell us about yourself"]
    assert part_attr(document, "control", "name") == ["bio"]
    assert LazyHTML.text(part(document, "control")) |> String.trim() == "Hello"
  end

  test "keeps the root hooks off the control", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", radius: "xl", resize: "both"))

    assert part_attr(document, "control", "data-size") == []
    assert part_attr(document, "control", "data-radius") == []
    assert part_attr(document, "control", "data-resize") == []
  end

  test "maps autogrow onto the root and writes row limits", %{wrapper: wrapper} do
    document = render(wrapper, :autogrow, %{autogrow: true, min_rows: 2, max_rows: 8})

    assert attr(document, :textarea, "data-autogrow") == [""]

    style = part_attr(document, "control", "style") |> Enum.join("")
    assert style =~ "--fl-textarea-min-rows: 2"
    assert style =~ "--fl-textarea-max-rows: 8"
    assert part_attr(document, "control", "rows") == ["2"]
  end

  test "leaves the control untouched when autogrow is off", %{wrapper: wrapper} do
    document = render(wrapper, :autogrow, %{autogrow: false, min_rows: 2, max_rows: 8})

    assert attr(document, :textarea, "data-autogrow") == []
    assert part_attr(document, "control", "rows") == []
    assert part_attr(document, "control", "style") == []
  end

  test "forwards a form field", %{wrapper: wrapper} do
    form = Component.to_form(%{"bio" => "Hello"}, as: :user)

    document = render(wrapper, :field_textarea, %{field: form[:bio]})

    assert part_attr(document, "control", "id") == ["user_bio"]
    assert part_attr(document, "control", "name") == ["user[bio]"]
    assert part_attr(document, "control", "rows") == ["6"]
  end
end
