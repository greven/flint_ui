defmodule FlintUIDocs.MarkdownRendererTest do
  use ExUnit.Case, async: false

  alias FlintUIDocs.{GuideRenderer, MarkdownRenderer}

  test "highlights every language currently used by the docs" do
    samples = [
      {"heex", ~s(<.button variant="solid">Save</.button>)},
      {"elixir", "defmodule Example do\nend"},
      {"bash", "mix deps.get"},
      {"css", ".button { color: red; }"}
    ]

    for {language, code} <- samples do
      document =
        code
        |> MarkdownRenderer.render_code(language)
        |> LazyHTML.from_fragment()

      assert LazyHTML.query(
               document,
               ~s(pre.lumis code.language-#{language}[translate="no"][tabindex="0"] span.l-line)
             )
             |> Enum.count() > 0

      assert LazyHTML.query(document, "span.l-line span") |> Enum.count() > 0
    end
  end

  test "static and dynamic rendering preserve the exact source" do
    code = """
    <.button>
      <:leading><.icon name="lucide-plus" /></:leading>
      New item
    </.button>
    <.button trigger>Filters</.button>
    """

    dynamic_html = MarkdownRenderer.render_code(code, "heex")
    assert code_text(dynamic_html) == String.trim(code)

    static_html =
      "```heex\n#{code}```"
      |> GuideRenderer.render()
      |> Enum.map_join(& &1.html)

    assert code_text(static_html) == String.trim(code)
    assert code_text(static_html) == code_text(dynamic_html)
  end

  test "embedded fence text remains code instead of becoming Markdown" do
    code = "<.button>Save</.button>\n```elixir\nthis remains text\n```"
    document = code |> MarkdownRenderer.render_code("heex") |> LazyHTML.from_fragment()

    assert code_text(document) == code
    assert LazyHTML.query(document, "code.language-heex") |> Enum.count() == 1
    assert LazyHTML.query(document, "code.language-elixir") |> Enum.count() == 0
  end

  test "unknown languages fall back to escaped plaintext" do
    code = "plain <text> & stuff"
    document = code |> MarkdownRenderer.render_code("unknown") |> LazyHTML.from_fragment()

    assert code_text(document) == code
    assert LazyHTML.query(document, "pre.lumis code.language-plaintext") |> Enum.count() == 1
    assert LazyHTML.query(document, "span.l-line span") |> Enum.count() == 0
  end

  test "code markup cannot inject HTML into the page" do
    code = ~s|</code><script>alert("xss")</script><code>|
    html = MarkdownRenderer.render_code(code, "heex")
    document = LazyHTML.from_fragment(html)

    assert code_text(document) == code
    assert LazyHTML.query(document, "script") |> Enum.count() == 0
    refute html =~ "<script>"
  end

  defp code_text(%LazyHTML{} = document) do
    document
    |> LazyHTML.query("pre code")
    |> LazyHTML.text()
    |> String.trim()
  end

  defp code_text(html) when is_binary(html) do
    html
    |> LazyHTML.from_fragment()
    |> code_text()
  end
end
