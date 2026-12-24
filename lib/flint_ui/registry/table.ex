defmodule FlintUI.Registry.Table do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :table,
      base: FlintUI.Base.Table,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add table",
      css: "styled/table.css",
      blocks: table_blocks(),
      tokens: [:color, :radius, :spacing, :font, :duration, :ease],
      related: [:pagination],
      slots: [],
      props: [
        Prop.new(
          name: :size,
          values: ["sm", "md", "lg"],
          default: "md",
          doc:
            "The table density. `sm` tightens the cell padding for dense data, `md` is the default,
            and `lg` gives rows more room."
        ),
        Prop.new(
          name: :variant,
          values: ["simple", "outlined", "surface", "plain"],
          default: "simple",
          doc:
            "The border treatment. `simple` uses row dividers only, `outlined` adds a border without a fill,
            `surface` adds the border and a surface fill, and `plain` removes the dividers."
        ),
        Prop.new(
          name: :striped,
          values: [true, false],
          default: false,
          doc: "Whether even rows use the subtle surface step."
        ),
        Prop.new(
          name: :hover,
          values: [true, false],
          default: true,
          doc: "Whether rows highlight on hover. Set false for a static read-only table."
        ),
        Prop.new(
          name: :stack,
          values: [true, false],
          default: false,
          doc: "Stacks each row into label/value blocks below the `sm` breakpoint.
            Uses the string column labels; data mode only."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-table-bleed",
          default: "var(--fl-bleed, var(--fl-card-spacing, calc(var(--fl-spacing) * 6)))",
          doc: "How far a bleeding table extends past the parent's inline padding.
            A card supplies `--fl-card-spacing`; a custom container can set `--fl-bleed`."
        ),
        Var.new(
          name: "--fl-table-padding-inline",
          default: "var(--fl-spacing-md)",
          doc: "The cell inline padding; `size` selects it."
        ),
        Var.new(
          name: "--fl-table-padding-block",
          default: "var(--fl-spacing-sm)",
          doc: "The cell block padding; `size` selects it."
        ),
        Var.new(
          name: "--fl-table-border",
          default: "var(--fl-color-border)",
          doc: "The row divider and table edge color."
        ),
        Var.new(
          name: "--fl-table-surface",
          default: "transparent",
          doc: "The table fill, also used behind a sticky header.
            Set it to the surrounding surface when a sticky table sits on a tinted card."
        )
      ]
    }
  end

  # The size scale steps the block padding and font one token below the
  # size name; the inline padding follows the name directly.
  defp table_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(sm md lg),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [
              {"--fl-table-padding-inline", "var(--fl-spacing-{value})"},
              {"--fl-table-padding-block", "var(--fl-spacing-xs)"},
              {"font-size", "var(--fl-font-size-xs)"}
            ]
          }
        ],
        overrides: %{
          "md" => [
            {"--fl-table-padding-block", "var(--fl-spacing-sm)"},
            {"font-size", "var(--fl-font-size-sm)"}
          ],
          "lg" => [
            {"--fl-table-padding-block", "var(--fl-spacing-md)"},
            {"font-size", "var(--fl-font-size-md)"}
          ]
        }
      )
    ]
  end
end
