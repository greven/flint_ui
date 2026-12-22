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
        <.progress_ring value="40" size="lg" thickness="xl" color="danger" />
        """
      end

      def pixels(assigns) do
        ~H"""
        <.progress_ring value="40" size={40} />
        """
      end

      def indeterminate(assigns) do
        ~H"""
        <.progress_ring label="Loading" indeterminate="sweep" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "renders the styled marker and default hooks", %{wrapper: wrapper} do
    document = render(wrapper, :default)

    assert attr(document, :progress_ring, "data-progress_ring") == [""]
    assert attr(document, :progress_ring, "data-size") == ["md"]
    assert attr(document, :progress_ring, "data-thickness") == ["md"]
    assert attr(document, :progress_ring, "data-color") == ["primary"]
    assert attr(document, :progress_ring, "data-indeterminate") == ["spin"]
    assert attr(document, :progress_ring, "role") == ["progressbar"]
  end

  test "maps scale props onto the root hooks", %{wrapper: wrapper} do
    document = render(wrapper, :scaled)

    assert attr(document, :progress_ring, "data-size") == ["lg"]
    assert attr(document, :progress_ring, "data-thickness") == ["xl"]
    assert attr(document, :progress_ring, "data-color") == ["danger"]
  end

  test "converts a numeric pixel size to a rem custom property", %{wrapper: wrapper} do
    document = render(wrapper, :pixels)

    assert attr(document, :progress_ring, "data-size") == []

    assert style_vars(document, ~s([data-element="progress_ring"])) == %{
             "--fl-progress-ring-size" => "2.5rem"
           }
  end

  test "omitting value renders an indeterminate ring", %{wrapper: wrapper} do
    document = render(wrapper, :indeterminate)

    assert attr(document, :progress_ring, "data-indeterminate") == ["sweep"]
    assert attr(document, :progress_ring, "aria-valuenow") == []
  end
end
