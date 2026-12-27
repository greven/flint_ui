defmodule FlintUI.Registry.Prose do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :prose,
      base: FlintUI.Base.Prose,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add prose",
      css: "styled/prose.css",
      blocks: spacing_blocks(),
      tokens: [:color, :radius, :font, :spacing],
      primitives: [:typography],
      related: [:heading, :text, :list, :table],
      slots: [],
      props: [
        Prop.new(
          name: :size,
          primitive: :typography,
          values: ~w(sm md lg),
          default: "md",
          doc: "The body text size. Headings and code scale relative to it."
        ),
        Prop.new(
          name: :spacing,
          values: ~w(sm md lg),
          default: "md",
          doc:
            "The vertical rhythm between outer blocks and the tighter rhythm inside lists and blockquotes. The default `md` follows an ancestor's `--fl-flow` (such as a page content region's gap) when present; `sm` and `lg` pin the scale."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-prose-line-height",
          default: "calc(1.7 * var(--fl-line-height-factor))",
          doc: "The unitless body line height. Headings and code blocks use tighter leading."
        ),
        Var.new(
          name: "--fl-prose-flow",
          default: "var(--fl-flow, var(--fl-spacing-lg))",
          doc:
            "The block start margin between outer prose elements. Follows an ancestor's `--fl-flow` (a page content region publishes its gap there) when present, so prose inside a rhythm region keeps one scale; falls back to the spacing scale otherwise."
        ),
        Var.new(
          name: "--fl-prose-flow-nested",
          default: "var(--fl-spacing-sm)",
          doc: "The smaller rhythm between list items and nested block content."
        ),
        Var.new(
          name: "--fl-prose-anchor-offset",
          default: "var(--fl-shell-offset, var(--fl-spacing-3xl))",
          doc: "The scroll margin above linked headings, following the shell offset when present."
        )
      ]
    }
  end

  defp spacing_blocks do
    [
      Block.new(
        prop: :spacing,
        values: ~w(sm md lg),
        label: "spacing",
        rules: [
          %{
            selector: ~s([{marker}][data-spacing="{value}"]),
            declarations: [
              {"--fl-prose-flow", "var(--fl-spacing-{value})"},
              {"--fl-prose-flow-nested", "var(--fl-spacing-{value})"}
            ]
          }
        ],
        overrides: %{
          "sm" => [
            {"--fl-prose-flow", "var(--fl-spacing-md)"},
            {"--fl-prose-flow-nested", "var(--fl-spacing-xs)"}
          ],
          "md" => [
            {"--fl-prose-flow", "var(--fl-flow, var(--fl-spacing-lg))"},
            {"--fl-prose-flow-nested", "var(--fl-spacing-sm)"}
          ],
          "lg" => [
            {"--fl-prose-flow", "var(--fl-spacing-xl)"},
            {"--fl-prose-flow-nested", "var(--fl-spacing-md)"}
          ]
        }
      )
    ]
  end
end
