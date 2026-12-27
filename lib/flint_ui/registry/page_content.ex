defmodule FlintUI.Registry.PageContent do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :page_content,
      base: FlintUI.Base.PageContent,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add page_content",
      css: "styled/page_content.css",
      blocks: page_content_blocks(),
      tokens: [:spacing],
      slots: [],
      props: [
        Prop.new(
          name: :gap,
          values: ["0", "xs", "sm", "md", "lg", "xl", "2xl", "3xl"],
          default: "xl",
          doc:
            "The space between the page's top-level regions on the shared `--fl-spacing-*` scale.
            Use a stack inside one region when its own children need a different rhythm."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-page-content-padding-block",
          default: "var(--fl-spacing-lg)",
          doc:
            "The block padding above the first and below the last region. Inline padding comes from the ancestor: the shell's main gutter or a container."
        ),
        Var.new(
          name: "--fl-page-content-gap",
          default: "var(--fl-spacing-xl)",
          doc: "The space between the page's top-level regions; the `gap` prop sets it."
        ),
        Var.new(
          name: "--fl-flow",
          default: "var(--fl-page-content-gap)",
          doc:
            "The region's rhythm shared with descendants: prose inside the region follows this gap by default instead of its own scale."
        )
      ]
    }
  end

  # The gap scale; xl is the root default, so it needs no rule.
  defp page_content_blocks do
    [Block.gap_scale("--fl-page-content-gap", ~w(0 xs sm md lg 2xl 3xl))]
  end
end
