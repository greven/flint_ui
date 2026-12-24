defmodule FlintUI.Registry.ItemGroup do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :item_group,
      base: FlintUI.Base.ItemGroup,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add item_group",
      css: "styled/item_group.css",
      blocks: item_group_blocks(),
      tokens: [:color, :spacing],
      related: [:item],
      slots: [],
      props: [
        Prop.new(
          name: :attached,
          values: [true, false],
          default: false,
          doc:
            "Whether the rows are joined into one block with a single seam. The item behavior and slots are unchanged."
        ),
        Prop.new(
          name: :gap,
          values: ["0", "xs", "sm", "md", "lg", "xl", "2xl", "3xl"],
          default: "md",
          doc:
            "The space between rows on the shared `--fl-spacing-*` scale. `0` joins them with no gap. Ignored when `attached`."
        ),
        Prop.new(
          name: :striped,
          values: [true, false],
          default: false,
          doc:
            "Whether alternate rows carry a tinted overlay. It is a no-op for `ghost` items, which opt out of a surface."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-item-group-gap",
          default: "var(--fl-spacing-md)",
          doc: "The space between rows; the `gap` prop sets it from the spacing scale."
        ),
        Var.new(
          name: "--fl-item-group-stripe",
          default: "color-mix(in oklab, var(--fl-color-text) 3%, transparent)",
          doc: "The overlay tint painted on alternate rows; `striped` enables it."
        )
      ]
    }
  end

  # The gap scale; md is the root default, so it needs no rule.
  defp item_group_blocks do
    [Block.gap_scale("--fl-item-group-gap", ~w(0 xs sm lg xl 2xl 3xl))]
  end
end
