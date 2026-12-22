defmodule FlintUI.Styled.ToggleTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    wrapper =
      compile_wrapper!(:toggle, ~S'''
      def defaults(assigns) do
        ~H"""
        <.toggle>Bold</.toggle>
        """
      end

      def configured(assigns) do
        ~H"""
        <.toggle
          toggled
          variant="outline"
          active_variant="soft"
          color="primary"
          active_color="success"
          size="lg"
          pill
          justify="end"
          depth={false}
        >
          <:leading><span id="lead">L</span></:leading>
          Bold
          <:trailing><span id="trail">T</span></:trailing>
        </.toggle>
        """
      end

      def state_slots(assigns) do
        ~H"""
        <.toggle variant="ghost" toggled>
          <:on><span id="on">Muted</span></:on>
          <:off><span id="off">Sound on</span></:off>
        </.toggle>
        """
      end

      def loading(assigns) do
        ~H"""
        <.toggle loading>Save</.toggle>
        """
      end

      def icon_and_text(assigns) do
        ~H"""
        <.toggle icon="lucide-letter-b" text="Bold" />
        """
      end
      ''')

    %{wrapper: wrapper}
  end

  test "maps the default treatment onto the data hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert LazyHTML.tag(root(document, :toggle)) == ["button"]
    assert attr(document, :toggle, "data-toggle") == [""]
    assert attr(document, :toggle, "data-variant") == ["ghost"]
    assert attr(document, :toggle, "data-active-variant") == ["soft"]
    assert attr(document, :toggle, "data-color") == ["neutral"]
    assert attr(document, :toggle, "data-size") == ["md"]
    assert attr(document, :toggle, "data-justify") == ["center"]
    assert attr(document, :toggle, "aria-pressed") == ["false"]
  end

  test "maps overridden props and renders leading/trailing slots", %{wrapper: wrapper} do
    document = render(wrapper, :configured)

    assert attr(document, :toggle, "data-variant") == ["outline"]
    assert attr(document, :toggle, "data-active-variant") == ["soft"]
    assert attr(document, :toggle, "data-color") == ["primary"]
    assert attr(document, :toggle, "data-active-color") == ["success"]
    assert attr(document, :toggle, "data-size") == ["lg"]
    assert attr(document, :toggle, "data-pill") == [""]
    assert attr(document, :toggle, "data-justify") == ["end"]
    assert attr(document, :toggle, "data-depth") == []
    assert attr(document, :toggle, "aria-pressed") == ["true"]

    assert LazyHTML.query(document, "#lead") |> LazyHTML.text() == "L"
    assert LazyHTML.query(document, "#trail") |> LazyHTML.text() == "T"
  end

  test "renders on/off state slots in the DOM", %{wrapper: wrapper} do
    document = render(wrapper, :state_slots)

    assert attr(document, :toggle, "data-state") == ["on"]
    assert LazyHTML.query(document, ~s([data-part="on-state"])) |> LazyHTML.text() == "Muted"

    assert LazyHTML.query(document, ~s([data-part="off-state"])) |> LazyHTML.text() ==
             "Sound on"
  end

  test "a loading toggle sets aria-busy and aria-disabled but stays focusable", %{
    wrapper: wrapper
  } do
    document = render(wrapper, :loading)

    assert attr(document, :toggle, "data-loading") == [""]
    assert attr(document, :toggle, "aria-busy") == ["true"]
    assert attr(document, :toggle, "aria-disabled") == ["true"]
    assert attr(document, :toggle, "disabled") == []
  end

  test "icon and text are content shortcuts", %{wrapper: wrapper} do
    document = render(wrapper, :icon_and_text)

    assert LazyHTML.query(document, ~s([data-element="icon"])) |> LazyHTML.attribute("class") ==
             ["lucide-letter-b"]

    assert root(document, :toggle) |> LazyHTML.text() |> String.trim() == "Bold"
  end
end
