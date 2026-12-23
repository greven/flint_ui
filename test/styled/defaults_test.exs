defmodule FlintUI.Styled.DefaultsTest do
  use FlintUI.StyledCase, async: false

  # Config-based defaults are read at compile time, so each test compiles its
  # wrapper with the config in place and restores the env afterwards. The tag
  # keeps module names distinct across compiles of the same component.
  defp compile_with_config(config, name, examples, tag) do
    previous = Application.get_env(:flint_ui, :defaults)

    if config,
      do: Application.put_env(:flint_ui, :defaults, config),
      else: Application.delete_env(:flint_ui, :defaults)

    try do
      compile_generated!(name, examples, tag)
    after
      if previous,
        do: Application.put_env(:flint_ui, :defaults, previous),
        else: Application.delete_env(:flint_ui, :defaults)
    end
  end

  @button_examples ~S'''
  def plain(assigns) do
    ~H"""
    <.button>Hi</.button>
    """
  end

  def explicit(assigns) do
    ~H"""
    <.button variant="ghost" size="xs">Hi</.button>
    """
  end
  '''

  test "falls back to the prop default without config" do
    wrapper = compile_with_config(nil, :button, @button_examples, "NoConfig")
    document = render(wrapper, :plain)

    assert attr(document, "button", "data-variant") == ["surface"]
    assert attr(document, "button", "data-size") == ["md"]
    assert attr(document, "button", "data-depth") == [""]
    assert attr(document, "button", "data-uppercase") == []
  end

  test "config imposes defaults and explicit props win" do
    wrapper =
      compile_with_config(
        [button_variant: "solid", size: "lg", button_depth: false, button_uppercase: true],
        :button,
        @button_examples,
        "WithConfig"
      )

    document = render(wrapper, :plain)
    assert attr(document, "button", "data-variant") == ["solid"]
    assert attr(document, "button", "data-size") == ["lg"]
    assert attr(document, "button", "data-depth") == []
    assert attr(document, "button", "data-uppercase") == [""]

    document = render(wrapper, :explicit)
    assert attr(document, "button", "data-variant") == ["ghost"]
    assert attr(document, "button", "data-size") == ["xs"]
  end

  test "field controls share the input variant default" do
    wrapper =
      compile_with_config(
        [input_variant: "outlined"],
        :input,
        ~S'''
        def plain(assigns) do
          ~H"""
          <.input name="email" />
          """
        end
        ''',
        "Outlined"
      )

    document = render(wrapper, :plain)
    assert attr(document, "input", "data-variant") == ["outlined"]
  end

  test "card variant and depth follow config" do
    wrapper =
      compile_with_config(
        [card_variant: "soft", card_depth: false],
        :card,
        ~S'''
        def plain(assigns) do
          ~H"""
          <.card>Body</.card>
          """
        end
        ''',
        "Soft"
      )

    document = render(wrapper, :plain)
    assert attr(document, "card", "data-variant") == ["soft"]
    assert attr(document, "card", "data-depth") == []
  end
end
