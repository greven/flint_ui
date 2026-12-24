defmodule FlintUI.Registry.Empty do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :empty,
      base: FlintUI.Base.Empty,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add empty",
      css: "styled/empty.css",
      blocks: empty_blocks(),
      tokens: [:color, :radius, :font, :spacing],
      dependencies: [:icon],
      related: [:skeleton],
      props: [
        Prop.new(
          name: :variant,
          values: ~w(ghost outline soft),
          default: "ghost",
          doc: "The surface treatment. `ghost` is the bare centered composition,
            `outline` frames it as a standalone panel, and `soft`
            frames it with a subtle fill and edge."
        ),
        Prop.new(
          name: :size,
          values: ~w(sm md lg),
          default: "md",
          doc: "The empty-state scale. It controls the media tile, the title and
            description type sizes, the gap, and the block padding."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-empty-gap",
          default: "var(--fl-spacing-lg)",
          doc: "The gap between the header, body, actions, and footer."
        ),
        Var.new(
          name: "--fl-empty-max-width",
          default: "32rem",
          doc: "The maximum inline size of the header and body content."
        ),
        Var.new(
          name: "--fl-empty-media-size",
          default: "3.5rem",
          doc: "The inline and block size of the generated icon tile.
          The `size` prop sets it."
        ),
        Var.new(
          name: "--fl-empty-media-surface",
          default: "var(--fl-color-surface-subtle)",
          doc: "The fill behind the generated icon tile."
        ),
        Var.new(
          name: "--fl-empty-media-text",
          default: "var(--fl-color-text-toned)",
          doc: "The icon color inside the generated tile."
        )
      ]
    }
  end

  # The size scale steps every input; the sm row is the template and lg
  # overrides it wholesale.
  defp empty_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(sm lg),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [
              {"--fl-empty-gap", "var(--fl-spacing-md)"},
              {"--fl-empty-media-size", "2.5rem"},
              {"--_fl-empty-icon-size", "1.125rem"},
              {"--_fl-empty-title-size", "var(--fl-font-size-lg)"},
              {"--_fl-empty-description-size", "var(--fl-font-size-sm)"},
              {"--_fl-empty-padding-block", "var(--fl-spacing-xl)"}
            ]
          }
        ],
        overrides: %{
          "lg" => [
            {"--fl-empty-gap", "var(--fl-spacing-xl)"},
            {"--fl-empty-media-size", "4.5rem"},
            {"--_fl-empty-icon-size", "2rem"},
            {"--_fl-empty-title-size", "var(--fl-font-size-3xl)"},
            {"--_fl-empty-description-size", "var(--fl-font-size-xl)"},
            {"--_fl-empty-padding-block", "var(--fl-spacing-3xl)"}
          ]
        }
      )
    ]
  end
end
