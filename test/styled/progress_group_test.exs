defmodule FlintUI.Styled.ProgressGroupTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:progress_group, ~S'''
      def basic(assigns) do
        ~H"""
        <.progress_group
          max={@max}
          label={@label}
          show_status={@show_status}
          size={@size}
          color={@color}
          radius={@radius}
          class={@class}
        >
          <:segment
            :for={segment <- @segments}
            value={segment.value}
            label={Map.get(segment, :label)}
            color={Map.get(segment, :color)}
          />
        </.progress_group>
        """
      end

      def custom_status(assigns) do
        ~H"""
        <.progress_group max="100" label="Storage">
          <:status>{@status_text}</:status>
          <:segment value="42" label="Compute" />
          <:segment value="18" label="Storage" />
        </.progress_group>
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  defp defaults(overrides \\ %{}) do
    Map.merge(
      %{
        max: 128,
        label: "Storage",
        show_status: false,
        size: "md",
        color: "primary",
        radius: "full",
        segments: [
          %{value: 42, label: "Compute"},
          %{value: 18, label: "Storage"},
          %{value: 9, label: "Bandwidth"}
        ],
        class: nil
      },
      Map.new(overrides)
    )
  end

  test "maps styled props onto the group root", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults())

    assert attr(document, :progress_group, "data-progress_group") == [""]
    assert attr(document, :progress_group, "data-size") == ["md"]
    assert attr(document, :progress_group, "data-color") == ["primary"]
    assert attr(document, :progress_group, "data-radius") == ["full"]
    assert attr(document, :progress_group, "role") == ["progressbar"]
  end

  test "maps size, color, and radius overrides", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", color: "danger", radius: "md"))

    assert attr(document, :progress_group, "data-size") == ["lg"]
    assert attr(document, :progress_group, "data-color") == ["danger"]
    assert attr(document, :progress_group, "data-radius") == ["md"]
  end

  test "keeps the group hooks off the track", %{wrapper: wrapper} do
    document = render(wrapper, :basic, defaults(size: "lg", color: "danger", radius: "md"))

    assert part_attr(document, "track", "data-size") == []
    assert part_attr(document, "track", "data-color") == []
    assert part_attr(document, "track", "data-radius") == []
  end

  test "moves a per-segment color onto the segment", %{wrapper: wrapper} do
    segments = [
      %{value: 42, label: "Compute", color: "primary"},
      %{value: 18, label: "Storage", color: "info"},
      %{value: 9, label: "Bandwidth", color: "warning"}
    ]

    document = render(wrapper, :basic, defaults(segments: segments))

    assert part_attr(document, "segment", "data-color") == ["primary", "info", "warning"]
  end

  test "forwards a custom status slot", %{wrapper: wrapper} do
    document = render(wrapper, :custom_status, %{status_text: "60 GB of 100 GB used"})

    assert LazyHTML.text(part(document, "status")) |> String.trim() == "60 GB of 100 GB used"
  end
end
