defmodule FlintUI.Registry.NavlistItem do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Slot}

  def entry do
    %Entry{
      name: :navlist_item,
      base: FlintUI.Base.NavlistItem,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add navlist_item",
      css: "styled/navlist_item.css",
      blocks: navlist_item_blocks(),
      tokens: [:color, :font, :spacing, :radius, :duration, :ease, :control],
      related: [:navlist],
      dependencies: [:icon],
      slots: [
        Slot.new(name: :leading, doc: "Optional content rendered before the item's content."),
        Slot.new(name: :trailing, doc: "Optional content rendered after the item's content.")
      ],
      props: [],
      content_attrs: [
        Attr.new(
          name: :icon,
          type: :string,
          fills_content: true,
          doc: "An icon CSS class rendered before the item's content.
            The icon is decorative; pass `aria-label` when it is the only visible content."
        ),
        Attr.new(
          name: :trailing_icon,
          type: :string,
          doc: "An icon CSS class rendered after the item's content, such as a badge or chevron.
            The icon is decorative."
        ),
        Attr.new(
          name: :tooltip,
          type: :string,
          doc: "A label for the item's icon, rendered as a tooltip on hover and focus.
            Use it when the item is icon-only."
        ),
        Attr.new(
          name: :text,
          type: :string,
          fills_content: true,
          doc: "A text label rendered when the default slot is not given.
            The default slot wins when both are set."
        )
      ]
    }
  end

  # The row scale keys off the parent navlist's size; the sm row is the
  # template and lg overrides every declaration.
  defp navlist_item_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(sm lg),
        rules: [
          %{
            selector:
              ~s([data-element="navlist"][data-size="{value}"] [{marker}][data-navlist_item] > [data-part="content"]),
            declarations: [
              {"min-block-size", "var(--fl-control-height-sm)"},
              {"gap", "var(--fl-control-gap-xs)"},
              {"padding", "var(--fl-spacing-xs) var(--fl-spacing-sm)"},
              {"font-size", "var(--fl-control-font-size-xs)"},
              {"line-height", "var(--fl-control-line-height-xs)"}
            ]
          },
          %{
            selector:
              ~s([data-element="navlist"][data-size="{value}"] [{marker}][data-navlist_item] [data-element="icon"]),
            declarations: [{"--fl-icon-size", "var(--fl-control-icon-xs)"}]
          }
        ],
        overrides: %{
          "lg" => [
            {"min-block-size", "2.75rem"},
            {"gap", "var(--fl-control-gap-lg)"},
            {"padding", "var(--fl-spacing-sm) var(--fl-spacing-md)"},
            {"font-size", "var(--fl-font-size-md)"},
            {"line-height", "var(--fl-line-height-md)"},
            {"--fl-icon-size", "var(--fl-control-icon-xl)"}
          ]
        }
      )
    ]
  end
end
