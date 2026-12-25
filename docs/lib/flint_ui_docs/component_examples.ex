defmodule FlintUIDocs.ComponentExamples do
  @moduledoc false

  alias FlintUIDocs.GuideRenderer

  def blocks(document) do
    intro = GuideRenderer.render(document.prose.intro, header_id_prefix: "module-")

    sections =
      Enum.flat_map(document.prose.sections, fn section ->
        markdown = "## #{section.title}\n\n#{section.body}"
        GuideRenderer.render(markdown, header_id_prefix: "module-")
      end)

    intro ++ sections
  end

  def ids(document) do
    for %{type: :example, id: id} <- blocks(document), do: id
  end
end
