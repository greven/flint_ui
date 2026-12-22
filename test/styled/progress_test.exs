defmodule FlintUI.Styled.ProgressTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:progress, ~S'''
      def basic(assigns) do
        ~H"""
        <.progress
          value={@value}
          max={@max}
          label={@label}
          show_status={@show_status}
          size={@size}
          color={@color}
          radius={@radius}
          striped={@striped}
          animated={@animated}
          class={@class}
        />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp defaults(overrides \\ %{}) do
    Map.merge(
      %{
        value: 40,
        max: 100,
        label: "Upload progress",
        show_status: false,
        size: "md",
        color: "primary",
        radius: "full",
        striped: false,
        animated: false,
        class: nil
      },
      Map.new(overrides)
    )
  end

  test "maps styled props onto the progress root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert attr(document, :progress, "data-progress") == [""]
    assert attr(document, :progress, "data-size") == ["md"]
    assert attr(document, :progress, "data-color") == ["primary"]
    assert attr(document, :progress, "data-radius") == ["full"]
    assert attr(document, :progress, "data-striped") == []
    assert attr(document, :progress, "data-animated") == []
    assert attr(document, :progress, "role") == ["progressbar"]
  end

  test "maps size, color, and radius overrides", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", color: "danger", radius: "md"))

    assert attr(document, :progress, "data-size") == ["lg"]
    assert attr(document, :progress, "data-color") == ["danger"]
    assert attr(document, :progress, "data-radius") == ["md"]
  end

  test "marks a striped fill", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(striped: true))

    assert attr(document, :progress, "data-striped") == [""]
  end

  test "marks an animated fill without requiring striped", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(animated: true))

    assert attr(document, :progress, "data-animated") == [""]
    assert attr(document, :progress, "data-striped") == []
  end

  test "writes a raw color to the root CSS input", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(color: "#1D72FE"))

    assert attr(document, :progress, "data-color") == []
    assert attr(document, :progress, "style") |> Enum.join() =~ "--fl-progress-color: #1D72FE"
  end

  test "forwards the headless ARIA contract", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(show_status: true, value: 72, max: 90))

    assert attr(document, :progress, "aria-valuenow") == ["72"]
    assert attr(document, :progress, "aria-valuemax") == ["90"]
    assert attr(document, :progress, "aria-valuetext") == ["80%"]
    assert LazyHTML.text(part(document, "status")) |> String.trim() == "80%"
  end
end
