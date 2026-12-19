defmodule FlintUI.Styled.ProgressRingTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:progress_ring, ~S'''
      def default(assigns) do
        ~H"""
        <.progress_ring value="40" />
        """
      end

      def scaled(assigns) do
        ~H"""
        <.progress_ring value="40" size="lg" />
        """
      end

      def pixels(assigns) do
        ~H"""
        <.progress_ring value="40" size={40} />
        """
      end

      def string_pixels(assigns) do
        ~H"""
        <.progress_ring value="40" size="40" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "defaults the size to md", %{wrapper: wrapper} do
    document = render(wrapper, :default)

    assert attr(document, :progress_ring, "data-size") == ["md"]
    assert style_vars(document, ~s([data-element="progress_ring"])) == %{}
  end

  test "maps a scale size onto the data hook", %{wrapper: wrapper} do
    document = render(wrapper, :scaled)

    assert attr(document, :progress_ring, "data-size") == ["lg"]
    assert style_vars(document, ~s([data-element="progress_ring"])) == %{}
  end

  test "converts a numeric pixel size to rem", %{wrapper: wrapper} do
    document = render(wrapper, :pixels)

    assert attr(document, :progress_ring, "data-size") == []

    assert style_vars(document, ~s([data-element="progress_ring"])) == %{
             "--fl-progress-ring-size" => "2.5rem"
           }
  end

  test "accepts a numeric string as a pixel size", %{wrapper: wrapper} do
    document = render(wrapper, :string_pixels)

    assert attr(document, :progress_ring, "data-size") == []

    assert style_vars(document, ~s([data-element="progress_ring"])) == %{
             "--fl-progress-ring-size" => "2.5rem"
           }
  end
end
