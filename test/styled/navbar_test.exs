defmodule FlintUI.Styled.NavbarTest do
  use FlintUI.StyledCase, async: true

  setup_all do
    module = Module.concat([FlintUITest, Styled, NavbarSet])

    Code.compile_string(~s'''
    defmodule #{inspect(module)} do
      use Phoenix.Component

      #{FlintUI.Generator.component_source(:navbar)}
      #{FlintUI.Generator.component_source(:navbar_item)}
      #{FlintUI.Generator.component_source(:navbar_menu)}
      #{FlintUI.Generator.component_source(:navbar_menu_item)}

      def defaults(assigns) do
        ~H"""
        <.navbar>
          <.navbar_item navigate="/">Home</.navbar_item>
          <.navbar_item navigate="/projects" active>Projects</.navbar_item>
        </.navbar>
        """
      end

      def props(assigns) do
        ~H"""
        <.navbar
          variant="outlined"
          color="primary"
          size="lg"
          gap="lg"
          grow
          justify="between"
          bleed
          disabled
          loop={false}
          scrollable
          fadable
        >
          <.navbar_item navigate="/">Home</.navbar_item>
        </.navbar>
        """
      end
    end
    ''')

    %{wrapper: module}
  end

  test "maps the default navbar hooks", %{wrapper: wrapper} do
    document = render(wrapper, :defaults)

    assert attr(document, :navbar, "data-navbar") == [""]
    assert attr(document, :navbar, "aria-label") == ["Primary"]
    assert attr(document, :navbar, "data-gap") == ["xs"]
    assert attr(document, :navbar, "data-outline") == [""]
    assert attr(document, :navbar, "data-bleed") == []
  end

  test "maps variant, color, size, gap, grow, justify, and bleed props", %{wrapper: wrapper} do
    document = render(wrapper, :props)

    assert attr(document, :navbar, "data-variant") == ["outlined"]
    assert attr(document, :navbar, "data-color") == ["primary"]
    assert attr(document, :navbar, "data-size") == ["lg"]
    assert attr(document, :navbar, "data-gap") == ["lg"]
    assert attr(document, :navbar, "data-grow") == [""]
    assert attr(document, :navbar, "data-justify") == ["between"]
    assert attr(document, :navbar, "data-bleed") == [""]
  end

  test "forwards disabled, loop, scrollable, and fadable base attributes", %{wrapper: wrapper} do
    document = render(wrapper, :props)

    assert attr(document, :navbar, "data-disabled") == [""]
    assert attr(document, :navbar, "inert") == [""]
    assert attr(document, :navbar, "data-loop") == ["false"]
    assert attr(document, :navbar, "data-scrollable") == [""]
    assert attr(document, :navbar, "data-fadable") == [""]
  end
end
