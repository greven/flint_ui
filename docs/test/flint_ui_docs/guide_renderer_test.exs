defmodule FlintUIDocs.GuideRendererTest do
  use ExUnit.Case, async: true

  alias FlintUIDocs.{GuideRenderer, GuideSource}

  @anchors %{
    "introduction" => ["choose-a-layer", "start-building"],
    "installation" => [
      "1-add-the-dependencies",
      "2-run-setup",
      "3-replace-generated-corecomponents",
      "4-verify"
    ],
    "quickstart" => ["render-a-component", "handle-an-event"],
    "theming" => ["override-tokens", "schemes-and-presets", "add-a-palette-hue"],
    "forms" => ["fields-and-validation", "choices", "uploads"],
    "customization" => [
      "1-override-tokens",
      "2-target-component-hooks",
      "3-eject-a-component",
      "4-use-headless-components"
    ]
  }

  test "every guide keeps the ExDoc section anchors" do
    for {id, expected} <- @anchors do
      ids =
        id
        |> render_guide()
        |> LazyHTML.from_fragment()
        |> LazyHTML.query("h2[id], h3[id]")
        |> LazyHTML.attribute("id")

      assert ids == expected
    end
  end

  test "the loader uses the exact ExDoc source and edits flow into the output" do
    {guide, markdown} = GuideSource.fetch!("introduction")

    assert markdown == guide |> GuideSource.source_path() |> File.read!()

    sentinel = "Canonical source edit sentinel."
    refute render_markdown(markdown) =~ sentinel
    assert render_markdown(markdown <> "\n\n" <> sentinel <> "\n") =~ sentinel
  end

  test "canonical guide links resolve to docs-app routes" do
    hrefs =
      "introduction"
      |> render_guide()
      |> LazyHTML.from_fragment()
      |> LazyHTML.query("a")
      |> LazyHTML.attribute("href")

    assert "/docs/getting-started/installation" in hrefs
    assert "/docs/getting-started/quickstart" in hrefs
    refute Enum.any?(hrefs, &String.ends_with?(&1, ".md"))
  end

  test "an example marker preserves its code block without rendering the marker" do
    {_guide, markdown} = GuideSource.fetch!("quickstart")
    blocks = GuideRenderer.render(markdown)
    example = Enum.find(blocks, &(&1.type == :example))

    assert example.id == "counter-basic"
    refute Enum.any?(blocks, &(&1.html =~ "flint:example"))

    document = LazyHTML.from_fragment(example.html)

    assert LazyHTML.query(document, "pre.lumis code.language-heex span.l-line")
           |> Enum.count() > 0

    code =
      document
      |> LazyHTML.query("pre code")
      |> LazyHTML.text()

    assert code =~ ~s(<.button phx-click="increment">Increment</.button>)
  end

  test "component prose can preserve ExDoc module anchors" do
    html =
      "## Examples\n\nBody\n"
      |> GuideRenderer.render(header_id_prefix: "module-")
      |> Enum.map_join(& &1.html)

    assert html =~ ~s(<h2 id="module-examples">)
  end

  test "raw HTML is omitted while Markdown remains rendered" do
    html =
      render_markdown("""
      # Title

      **safe**

      <script>alert('xss')</script>
      """)

    assert html =~ "<strong>safe</strong>"
    refute html =~ "<script"
    refute html =~ "alert('xss')"
  end

  test "a marker without a following fence fails clearly" do
    assert_raise ArgumentError, ~r/followed immediately by a fenced code block/, fn ->
      GuideRenderer.render("<!-- flint:example id=\"example\" -->\n\nNot code.\n")
    end
  end

  defp render_guide(id) do
    {_guide, markdown} = GuideSource.fetch!(id)
    render_markdown(markdown)
  end

  defp render_markdown(markdown) do
    markdown |> GuideRenderer.render() |> Enum.map_join(& &1.html)
  end
end
