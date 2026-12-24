defmodule FlintUI.Registry.DataList do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :data_list,
      base: FlintUI.Base.DataList,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add data_list",
      css: "styled/data_list.css",
      blocks: data_list_blocks(),
      tokens: [:color, :font, :spacing],
      related: [
        {:data_list_item, nav: true},
        :item,
        :list
      ],
      slots: [],
      props: [
        Prop.new(
          name: :align,
          values: ["start", "center", "end", "baseline", "stretch"],
          default: "start",
          doc:
            "The cross-axis alignment of the items in a horizontal list. `stretch` fills the line, while `start`,
            `center`, `end`, and `baseline` align the items within it."
        ),
        Prop.new(
          name: :gap,
          values: ["0", "xs", "sm", "md", "lg", "xl", "2xl", "3xl"],
          default: "sm",
          doc:
            "The space between items on the shared `--fl-spacing-*` scale. It also separates wrapped lines in a
            horizontal list and sets the space on both sides of a divided seam. `0` joins them with no gap."
        ),
        Prop.new(
          name: :justify,
          values: ["start", "center", "end", "between", "around", "evenly", "split"],
          default: "start",
          doc:
            "The main-axis distribution of the items. `between` spreads them across a line. `split` keeps
            the last item at the inline end on every wrapped line."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-data-list-gap",
          default: "var(--fl-spacing-sm)",
          doc:
            "The space between items, between wrapped lines, and on both sides of a divided seam;
            the `gap` prop sets it from the spacing scale."
        ),
        Var.new(
          name: "--fl-data-list-justify",
          default: "flex-start",
          doc:
            "The main-axis distribution; the `justify` prop sets it. `split` sets it to `flex-start`
            and pins the last item to the inline end."
        ),
        Var.new(
          name: "--fl-data-list-align",
          default: "flex-start",
          doc: "The cross-axis alignment; the `align` prop sets it from the scale."
        )
      ]
    }
  end

  # The size scale follows the font tokens; md is the root default.
  defp data_list_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-data_list][data-size="{value}"]),
            declarations: [
              {"font-size", "var(--fl-font-size-{value})"},
              {"line-height", "var(--fl-line-height-{value})"}
            ]
          }
        ]
      )
    ]
  end
end
