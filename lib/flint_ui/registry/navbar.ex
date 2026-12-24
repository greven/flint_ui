defmodule FlintUI.Registry.Navbar do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :navbar,
      base: FlintUI.Base.Navbar,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add navbar navbar_item navbar_menu navbar_menu_item",
      css: "styled/navbar.css",
      blocks: navbar_blocks(),
      tokens: [:color, :font, :spacing, :radius, :duration, :ease, :control],
      related: [{:navbar_item, nav: true}, {:navbar_menu, nav: true}],
      slots: [],
      props: [
        Prop.new(
          name: :variant,
          values: ["segmented", "outlined", "minimal"],
          default: "segmented",
          doc:
            "The visual treatment of the navbar. `segmented` paints an inset fill behind the active item;
            `outlined` keeps that fill and adds a shared rule below the list with the active indicator on it;
            `minimal` renders plain links with no fill or rule."
        ),
        Prop.new(
          name: :outline,
          values: [true, false],
          default: true,
          doc:
            "Draws the shared rule below the list in the outlined variant. Set it to `false`
            when the navbar sits on an edge that another element already draws, such as a header's
            bottom border: the rule becomes transparent and the active indicator paints over the shared edge,
            leaving one border. The active fill and indicator are unchanged; other variants ignore it."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary"],
          default: "neutral",
          allow_custom: true,
          doc:
            "The theme color the active state is built from, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent."
        ),
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The control size of the items, menu triggers, and menu items."
        ),
        Prop.new(
          name: :gap,
          values: ["0", "xs", "sm", "md", "lg", "xl", "2xl", "3xl"],
          default: "xs",
          doc: "The space between items on the shared `--fl-spacing-*` scale.
            The same gap separates wrapped lines. `0` joins the items with no gap."
        ),
        Prop.new(
          name: :grow,
          values: [true, false],
          default: false,
          doc: "Whether the items share the available width.
            Ignored when `scrollable` or `fadable` is set."
        ),
        Prop.new(
          name: :justify,
          values: ["start", "center", "end", "between"],
          default: "start",
          doc: "Where the items sit in the list. `between` uses space-between.
            Ignored when `grow` fills the row."
        ),
        Prop.new(
          name: :bleed,
          values: [true, false],
          default: false,
          doc: "Whether the item inline padding sits outside the navbar box, so the first and
            last items start on the content edge of the container the navbar is placed in.
            Use it for a section nav in a header's secondary row or under a page header,
            where the items should line up with the brand and the page content.
            The inset follows `size`; the variant, fill, and gap are unchanged."
        )
      ],
      color_vars: [
        fill: "--fl-navbar-color",
        on_text: "--fl-navbar-text-active",
        soft: "--fl-navbar-active"
      ],
      vars: [
        Var.new(
          name: "--fl-navbar-gap",
          default: "var(--fl-spacing-xs)",
          doc: "The space between items; the `gap` prop sets it from the spacing scale.
            The same gap separates wrapped lines."
        ),
        Var.new(
          name: "--fl-navbar-text",
          default: "var(--fl-color-text-muted)",
          doc: "The resting label color of items and menu triggers."
        ),
        Var.new(
          name: "--fl-navbar-text-active",
          default: "var(--fl-color-text)",
          doc: "The label color of an active item or an open menu trigger.
            The selected color's on-soft tone is used; neutral keeps the plain foreground text."
        ),
        Var.new(
          name: "--fl-navbar-highlight",
          default: "var(--fl-color-surface-subtle)",
          doc:
            "The hover background behind an item or menu trigger in the segmented and outlined variants."
        ),
        Var.new(
          name: "--fl-navbar-active",
          default: "var(--fl-color-surface-strong)",
          doc:
            "The background behind an active item or open menu trigger in the segmented and outlined variants.
            The selected color's soft tone is used; neutral keeps `surface-strong`.
            The minimal variant paints no background."
        ),
        Var.new(
          name: "--fl-navbar-color",
          default: "var(--fl-color-text)",
          doc: "The active indicator color in the outlined variant, following the `color` prop."
        )
      ]
    }
  end

  # Navbar size scales (xs, sm, lg, xl — md is the root default). Several
  # families iterate the same values with stepped mappings: the root item
  # padding, item content metrics, item gap, menu trigger gap (xs/sm only),
  # icon size, and menu indicator size.
  defp navbar_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-navbar][data-size="{value}"]),
            declarations: [
              {"--__fl-navbar-item-padding-inline", "var(--fl-control-padding-x-{value})"}
            ]
          }
        ],
        overrides: %{
          "lg" => [{"--__fl-navbar-item-padding-inline", "var(--fl-control-padding-x-md)"}],
          "xl" => [{"--__fl-navbar-item-padding-inline", "var(--fl-control-padding-x-lg)"}]
        }
      ),
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: [
              ~s|[{marker}][data-size="{value}"]|,
              ~s|:is([data-element="navbar_item"] > [data-part="content"],|,
              ~s|[data-element="navbar_menu"] > [data-part="trigger"],|,
              ~s|[data-element="navbar_menu_item"] > [data-part="content"])|
            ],
            declarations: [
              {"min-block-size", "var(--fl-control-height-{value})"},
              {"padding-inline", "var(--__fl-navbar-item-padding-inline)"},
              {"font-size", "var(--fl-control-font-size-{value})"},
              {"line-height", "var(--fl-control-line-height-{value})"}
            ]
          }
        ],
        overrides: %{
          "sm" => [{"font-size", "var(--fl-control-font-size-xs)"}],
          "lg" => [{"font-size", "var(--fl-control-font-size-md)"}],
          "xl" => [{"font-size", "var(--fl-control-font-size-lg)"}]
        }
      ),
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: [
              ~s|[{marker}][data-size="{value}"]|,
              ~s|:is([data-element="navbar_item"] > [data-part="content"],|,
              ~s|[data-element="navbar_menu_item"] > [data-part="content"])|
            ],
            declarations: [{"gap", "var(--fl-control-gap-{value})"}]
          }
        ],
        overrides: %{
          "sm" => [{"gap", "var(--fl-control-gap-xs)"}],
          "lg" => [{"gap", "var(--fl-control-gap-md)"}],
          "xl" => [{"gap", "var(--fl-control-gap-lg)"}]
        }
      ),
      Block.new(
        prop: :size,
        values: ~w(xs sm),
        rules: [
          %{
            selector:
              ~s([{marker}][data-size="{value}"] [data-element="navbar_menu"] > [data-part="trigger"]),
            declarations: [{"gap", "var(--fl-control-gap-{value})"}]
          }
        ]
      ),
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector: [
              ~s|[{marker}][data-size="{value}"]|,
              ~s|:is([data-element="navbar_item"], [data-element="navbar_menu"],|,
              ~s|[data-element="navbar_menu_item"]) [data-element="icon"]|
            ],
            declarations: [{"--fl-icon-size", "var(--fl-control-icon-{value})"}]
          }
        ]
      ),
      Block.new(
        prop: :size,
        values: ~w(xs sm lg xl),
        rules: [
          %{
            selector:
              ~s([{marker}][data-size="{value}"] [data-element="navbar_menu"] > [data-part="trigger"] > [data-part="indicator"]),
            declarations: [
              {"inline-size", "var(--fl-control-icon-{value})"},
              {"block-size", "var(--fl-control-icon-{value})"}
            ]
          }
        ]
      )
    ]
  end
end
