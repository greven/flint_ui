defmodule FlintUI.JITTest do
  use ExUnit.Case, async: true

  alias FlintUI.JIT
  alias FlintUI.JIT.Plugins.Utilities

  defp config(overrides) do
    Map.merge(
      %{
        mode: :jit,
        runtime: true,
        sources: [],
        safelist: [],
        plugins: [Utilities]
      },
      Map.new(overrides)
    )
  end

  defp compile(source, overrides \\ []) do
    JIT.compile_source(source, config(overrides))
  end

  test "compiles a named utility" do
    css = compile("fl-flex")

    assert css =~ ".fl-flex { display: flex }"
    assert css =~ "@layer base, components, utilities, focus;"
  end

  test "breakpoints wrap the rule in a media query" do
    css = compile("md:fl-block")

    assert css =~ "@media (min-width: 48rem) {"
    assert css =~ ".md\\:fl-block { display: block }"
  end

  test "selector states compose after the class" do
    css = compile("hover:fl-bg-primary")

    assert css =~ ".hover\\:fl-bg-primary:hover {"
    assert css =~ "background-color: var(--fl-color-primary)"
  end

  test "unknown tokens are dropped" do
    css = compile("fl-not-a-real-utility")

    refute css =~ "fl-not-a-real-utility"
    assert css =~ "@layer base, components, utilities, focus;"
  end

  test "LiveView loading variants match the element and its ancestors" do
    css = compile("phx-click-loading:fl-opacity-50")

    assert css =~
             ".phx-click-loading.phx-click-loading\\:fl-opacity-50, .phx-click-loading .phx-click-loading\\:fl-opacity-50 { opacity: 0.5 }"

    css = compile("phx-submit-loading:fl-hidden")
    assert css =~ ".phx-submit-loading .phx-submit-loading\\:fl-hidden"

    css = compile("phx-change-loading:fl-hidden")
    assert css =~ ".phx-change-loading .phx-change-loading\\:fl-hidden"
  end

  test "static mode emits every base utility without variants" do
    css = JIT.build(config(mode: :static))

    assert css =~ ".fl-flex { display: flex }"
    assert css =~ ".fl-stack {"
    refute css =~ ".md\\:fl-flex"
  end

  test "off mode emits nothing" do
    assert JIT.build(config(mode: :off)) == ""
  end
end
