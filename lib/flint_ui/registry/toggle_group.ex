defmodule FlintUI.Registry.ToggleGroup do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop}

  @colors ["neutral", "info", "success", "warning", "danger", "primary"]
  @variants ["solid", "soft", "subtle", "surface", "outline", "ghost", "link"]

  def entry do
    %Entry{
      name: :toggle_group,
      base: FlintUI.Base.ToggleGroup,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add toggle_group",
      css: "styled/toggle_group.css",
      blocks: toggle_group_blocks(),
      primitives: [:control],
      tokens: [:color, :radius, :font, :spacing, :control, :duration, :ease],
      related: [:group, :toggle, :radio_group, :tabs],
      dependencies: [:icon],
      props: [
        Prop.new(
          name: :attached,
          values: [true, false],
          default: false,
          doc: "Whether the option buttons are joined into one block with a single seam.
            The selection behavior is unchanged."
        ),
        Prop.new(
          name: :surface,
          values: ["none", "solid", "soft", "strong", "transparent"],
          default: "none",
          resolved: ["none"],
          doc:
            "Set a surface to wrap the options in a padded, bordered shell. `solid` is the base surface,
            `soft` and `strong` step up the neutral ladder, and `transparent` keeps the frame without a fill.
            The shell follows `size` and `radius`, wraps options at their natural size unless `fit`
            constrains them, and its inset stays concentric with the options."
        ),
        Prop.new(
          name: :variant,
          primitive: :control,
          values: @variants,
          default: "ghost",
          doc: "The visual treatment of an unselected option."
        ),
        Prop.new(
          name: :active_variant,
          primitive: :control,
          state: "on",
          values: ["inherit"] ++ @variants,
          default: "soft",
          resolved: ["inherit"],
          doc: "The visual treatment of a selected option. `inherit` follows `variant` instead."
        ),
        Prop.new(
          name: :color,
          primitive: :control,
          values: @colors,
          default: "neutral",
          allow_custom: true,
          doc: "The theme color of an unselected option, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE`."
        ),
        Prop.new(
          name: :active_color,
          primitive: :control,
          values: ["inherit"] ++ @colors,
          default: "inherit",
          allow_custom: true,
          resolved: ["inherit"],
          doc:
            "The theme color of a selected option. `inherit` follows `color`. Accepts the same roles,
            palette hues, and raw colors as `color`."
        ),
        Prop.new(
          name: :size,
          primitive: :control,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The option height, padding, and type scale. With `surface` and `fit`,
            the shell takes this overall height and the options inset to fit."
        ),
        Prop.new(
          name: :radius,
          primitive: :control,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The corner radius of the group and its surface, following the shared radius scale.
            Use `pill` for a fully rounded segmented control."
        ),
        Prop.new(
          name: :pill,
          primitive: :control,
          values: [true, false],
          default: false,
          doc: "Whether the options are fully rounded pills.
            It composes with `attached` for a pill-shaped segmented control."
        ),
        Prop.new(
          name: :square,
          primitive: :control,
          values: [true, false],
          default: false,
          doc: "Whether every option is square. Use it for icon-only toggle groups."
        ),
        Prop.new(
          name: :fit,
          values: [true, false],
          default: false,
          doc: "Whether the shell constrains the options to the control height scale, so the
            group matches a standalone control's height in a row. Without it, options keep their
            natural size inside the shell padding."
        )
      ],
      color_vars: [
        fill: "--fl-control-color",
        on_fill: "--fl-control-color-content",
        on_text: "--fl-control-text"
      ],
      active_color: %{
        prop: :active_color,
        inherit: "inherit",
        vars: [
          fill: "--fl-control-active-color",
          on_fill: "--fl-control-active-color-content",
          on_text: "--fl-control-active-text",
          soft: "--fl-control-active-soft",
          soft_border: "--fl-control-active-soft-border"
        ]
      }
    }
  end

  # Toggle group scales: the surface shell radius (none, xs, sm, lg, xl — md is
  # the root default; pill overrides it later in the file) and the surface item
  # block-size per size.
  defp toggle_group_blocks do
    [
      Block.new(
        prop: :radius,
        values: ~w(none xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-toggle_group][data-surface][data-radius="{value}"]),
            declarations: [{"--_toggle-group-shell-radius", "var(--fl-radius-{value})"}]
          }
        ],
        overrides: %{"none" => [{"--_toggle-group-shell-radius", "0px"}]}
      ),
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector:
              ~s([{marker}][data-toggle_group][data-surface][data-fit] > [data-part="item"][data-size="{value}"]),
            declarations: [
              {"block-size",
               "calc(var(--fl-control-height-{value}) - var(--_toggle-group-surface-inset) * 2 - 2px)"}
            ]
          }
        ]
      )
    ]
  end
end
