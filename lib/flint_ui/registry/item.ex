defmodule FlintUI.Registry.Item do
  @moduledoc false

  alias FlintUI.Registry.{Entry, Prop, Var}

  def entry do
    %Entry{
      name: :item,
      base: FlintUI.Base.Item,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add item",
      css: "styled/item.css",
      tokens: [:color, :radius, :spacing, :font, :duration, :ease],
      related: [:item_group],
      slots: [],
      props: [
        Prop.new(
          name: :variant,
          values: ["solid", "soft", "strong", "ghost"],
          default: "ghost",
          doc:
            "The row surface treatment, following the card's neutral ladder. `ghost` drops the surface and edge,
            `solid` is the base surface with a border, `soft` steps up to the subtle surface,
            and `strong` to the strong step."
        ),
        Prop.new(
          name: :size,
          values: ["sm", "md"],
          default: "md",
          doc: "The row spacing. `sm` tightens the padding and gap for dense lists."
        ),
        Prop.new(
          name: :outline,
          values: [true, false],
          default: true,
          doc: "Draws the row edge. The surface still follows `variant`;
          `ghost` already drops both the surface and the edge."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-item-surface",
          default: "transparent",
          doc: "The row fill; `variant` selects it."
        ),
        Var.new(
          name: "--fl-item-border",
          default: "transparent",
          doc: "The row edge; `variant` selects it."
        ),
        Var.new(
          name: "--fl-item-hover",
          default: "var(--fl-color-surface-subtle)",
          doc:
            "The fill while a linked row is hovered or focused. `soft` uses one step up and `strong`
            a stronger tint so the feedback stays visible on its fill."
        ),
        Var.new(
          name: "--fl-item-padding-block",
          default: "var(--fl-spacing-sm)",
          doc: "The block padding; `size` selects it."
        ),
        Var.new(
          name: "--fl-item-padding-inline",
          default: "var(--fl-spacing-md)",
          doc: "The inline padding; `size` selects it."
        )
      ]
    }
  end
end
