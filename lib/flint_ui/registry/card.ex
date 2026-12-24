defmodule FlintUI.Registry.Card do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :card,
      base: FlintUI.Base.Card,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add card",
      css: "styled/card.css",
      blocks: card_blocks(),
      tokens: [:color, :radius, :font, :shadow, :elevation, :spacing],
      primitives: [:elevation],
      slots: [],
      props: [
        Prop.new(
          name: :variant,
          values: ["solid", "soft", "strong", "ghost"],
          default: "solid",
          doc: "The neutral surface treatment of the card. `ghost` drops the card's own surface,
            border, highlight, and elevation, leaving a bare container."
        ),
        Prop.new(
          name: :body,
          values: [
            "seamless",
            "inset",
            "flush",
            "divided",
            "separated",
            "separated-header",
            "separated-footer"
          ],
          default: "seamless",
          doc: "How the header, body and footer are set apart."
        ),
        Prop.new(
          name: :footer_layout,
          values: ["inline", "between", "stack"],
          default: "inline",
          doc:
            "How the footer actions are laid out. `inline` keeps them at the inline end;
            `between` keeps them inline and spreads them across the footer, first at the start and last at the end;
            `stack` puts each action on its own full-width line, primary first. The last
            action slot stays the primary action: stacked, it renders on top."
        ),
        Prop.new(
          name: :spacing,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The internal spacing of the card."
        ),
        Prop.new(
          name: :outline,
          values: [true, false],
          default: true,
          doc:
            "Draws the card border and its top highlight. The outer ring and drop shadows follow `shadow`."
        ),
        Prop.new(
          name: :shadow,
          values: [true, false],
          default: true,
          doc:
            "Draws the card's outer ring and drop shadows. Tune the drop shadows with `--fl-elevation-level`
            or replace them with `--fl-card-shadow`; the border and its top highlight stay
            independent and follow `outline`."
        ),
        Prop.new(
          name: :depth,
          values: [true, false],
          default: true,
          doc: "Draws the top highlight and inner line that suggest depth. The border follows
            `outline` and the outer shadows follow `shadow`."
        ),
        Prop.new(
          name: :inverted,
          values: [true, false],
          default: false,
          doc: "Inverts the card's surface, text, border and divider colors."
        ),
        Prop.new(
          name: :indicator,
          values: [true, false],
          default: false,
          doc: "Marks a linked card as clickable with a dimmed arrow in the top-right corner
            and the `data-indicator` hook. Use it to show that the card is a link, that it
            leaves the site, or another purpose. It only applies to a linked card and does not
            change where the link opens; set `target` and `rel` when it should open in a new tab."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :indicator_icon,
          type: :string,
          default: "fl-icon-external",
          doc: "The icon class for the corner arrow. Defaults to the `external` semantic alias.
            Set it to a class from your icon set, or to an empty string to keep the
            `data-indicator` hook without an arrow."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-card-spacing",
          default: "calc(var(--fl-spacing) * 6)",
          doc: "The inline inset and gap between regions; the `spacing` prop sets it."
        ),
        Var.new(
          name: "--fl-card-surface",
          default: "var(--fl-color-surface)",
          doc: "The card's background surface; `variant` selects it."
        ),
        Var.new(
          name: "--fl-card-text",
          default: "var(--fl-color-text)",
          doc: "The text color on the card surface."
        ),
        Var.new(
          name: "--fl-card-border",
          default: "var(--fl-color-border)",
          doc: "The integrated card border and the source for dividers and panel borders.
            It feeds `--fl-elevation-border`."
        ),
        Var.new(
          name: "--fl-card-border-hover",
          default: "color-mix(in oklab, var(--fl-card-border), var(--fl-card-text) 20%)",
          doc:
            "The outline color while a linked card is hovered or focused. It defaults to the
            resting border plus a share of the card ink; set it per instance with `style` for a colored edge."
        ),
        Var.new(
          name: "--fl-card-shadow",
          default: "var(--fl-elevation-depth)",
          doc:
            "The drop-shadow depth; the border and its top highlight stay independent so `outline` and
            `shadow` can be toggled separately. Set it to `0 0 #0000` to remove the drop shadows.
            The ghost variant already clears it."
        )
      ]
    }
  end

  # The spacing scale is a literal multiplier of the base spacing unit.
  defp card_blocks do
    [
      Block.new(
        prop: :spacing,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-spacing="{value}"]),
            declarations: [{"--fl-card-spacing", "calc(var(--fl-spacing) * 6)"}]
          }
        ],
        overrides: %{
          "xs" => [{"--fl-card-spacing", "calc(var(--fl-spacing) * 3.5)"}],
          "sm" => [{"--fl-card-spacing", "calc(var(--fl-spacing) * 5)"}],
          "lg" => [{"--fl-card-spacing", "calc(var(--fl-spacing) * 7)"}],
          "xl" => [{"--fl-card-spacing", "calc(var(--fl-spacing) * 8)"}]
        }
      )
    ]
  end
end
