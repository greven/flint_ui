defmodule FlintUI.Registry.Group do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :group,
      base: FlintUI.Base.Group,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add group",
      css: "styled/group.css",
      blocks: group_blocks(),
      tokens: [:color, :radius, :spacing, :control],
      related: [:button, :toggle],
      slots: [],
      vars: [
        Var.new(
          name: "--fl-group-gap",
          default: "0",
          doc:
            "The gap between children; `attached` sets it to `0`, while every other group derives it from `size`."
        ),
        Var.new(
          name: "--fl-group-padding",
          default: "0",
          doc: "The shell padding; derived from `size` and `0` when the group has no `surface`."
        ),
        Var.new(
          name: "--fl-group-surface",
          default: "var(--fl-color-surface)",
          doc:
            "The shell surface; `surface` selects it. Set it to `transparent` for an outline-only frame."
        )
      ],
      props: [
        Prop.new(
          name: :attached,
          values: [true, false],
          default: false,
          doc: "Whether the children are joined into one block, sharing a seam.
            The group still only arranges them; each control keeps its own behavior."
        ),
        Prop.new(
          name: :surface,
          values: ["none", "solid", "soft", "strong", "transparent"],
          default: "none",
          resolved: ["none"],
          doc:
            "Set a surface to wrap the group in a padded, bordered shell; `none`
            (the default) leaves it bare. `solid` is the base surface, `soft` and `strong` step up
            the neutral ladder, and `transparent` keeps the frame without a fill. The shell composes with `attached`,
            stays on the control height scale for `size`, and derives the inset controls' corners from `radius`."
        ),
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc:
            "The group spacing and surface padding scale. Direct controls keep their own size; with `surface`,
            the shell insets each control to fit."
        ),
        Prop.new(
          name: :radius,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The corner radius of the surface shell, following the shared radius scale.
            Direct controls are inset and get the matching concentric radius."
        )
      ]
    }
  end

  # Group scales: the gap/padding literals per size, the surface control
  # block-size per size, and the surface shell radius (none, xs, sm, lg, xl —
  # md is the surface default).
  defp group_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [
              {"--fl-group-gap", "calc(var(--fl-spacing) * 0.75)"},
              {"--fl-group-padding", "calc(var(--fl-spacing) * 0.75)"}
            ]
          }
        ],
        overrides: %{
          "xs" => [
            {"--fl-group-gap", "calc(var(--fl-spacing) * 0.5)"},
            {"--fl-group-padding", "calc(var(--fl-spacing) * 0.5)"}
          ],
          "sm" => [
            {"--fl-group-gap", "calc(var(--fl-spacing) * 0.5)"},
            {"--fl-group-padding", "calc(var(--fl-spacing) * 0.5)"}
          ],
          "lg" => [
            {"--fl-group-gap", "calc(var(--fl-spacing) * 1)"},
            {"--fl-group-padding", "calc(var(--fl-spacing) * 1)"}
          ],
          "xl" => [
            {"--fl-group-gap", "calc(var(--fl-spacing) * 1)"},
            {"--fl-group-padding", "calc(var(--fl-spacing) * 1)"}
          ]
        }
      ),
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector:
              ~s([{marker}][data-group][data-surface] > [data-control][data-size="{value}"]),
            declarations: [
              {"block-size",
               "calc(var(--fl-control-height-{value}) - var(--_group-shell-inset) * 2)"}
            ]
          }
        ]
      ),
      Block.new(
        prop: :radius,
        values: ~w(none xs sm lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-group][data-surface][data-radius="{value}"]),
            declarations: [{"--_group-shell-radius", "var(--fl-radius-{value})"}]
          }
        ],
        overrides: %{"none" => [{"--_group-shell-radius", "0px"}]}
      )
    ]
  end
end
