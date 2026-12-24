defmodule FlintUI.Registry.NavlistGroup do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :navlist_group,
      base: FlintUI.Base.NavlistGroup,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add navlist_group",
      css: "styled/navlist_group.css",
      blocks: navlist_group_blocks(),
      tokens: [:color, :font, :spacing, :radius, :duration, :ease, :control],
      related: [:navlist],
      dependencies: [:icon],
      slots: [],
      props: [
        Prop.new(
          name: :variant,
          values: ~w(section label nav),
          default: "section",
          doc:
            "The header treatment. `section` is the uppercase section label used to group links,
            `label` is the same label in sentence case with a softer weight, and `nav` renders the
            header like a nav item so a collapsible branch or a favorites group reads as another row."
        ),
        Prop.new(
          name: :divider,
          values: [true, false],
          default: false,
          doc: "Draws a top rule above the group and adds section spacing.
            Use it between groups in settings and account navigation."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :icon,
          type: :string,
          doc: "An icon CSS class rendered before the header label. The icon is decorative."
        ),
        Attr.new(
          name: :trailing_icon,
          type: :string,
          doc:
            "An icon CSS class rendered after the header label and before the disclosure indicator.
            The icon is decorative."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-navlist-group-indent",
          default: "var(--fl-spacing-md)",
          doc: "How far the group's child list is indented from the header."
        ),
        Var.new(
          name: "--fl-navlist-group-text",
          default: "var(--fl-color-text-muted)",
          doc: "The color of the group header label."
        )
      ]
    }
  end

  # The row scale keys off the parent navlist's size; the sm row is the
  # template and lg overrides every declaration.
  defp navlist_group_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(sm lg),
        rules: [
          %{
            selector: [
              ~s|[data-element="navlist"][data-size="{value}"] [{marker}][data-variant="nav"]|,
              ~s|> [data-part="row"]|,
              ~s|> :is([data-part="trigger"], [data-part="header"])|
            ],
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
              ~s([data-element="navlist"][data-size="{value}"] [{marker}][data-variant="nav"] [data-element="icon"]),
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
