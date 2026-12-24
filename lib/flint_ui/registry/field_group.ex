defmodule FlintUI.Registry.FieldGroup do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :field_group,
      base: FlintUI.Base.FieldGroup,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add field_group",
      css: "styled/field_group.css",
      blocks: field_group_blocks(),
      tokens: [:spacing],
      related: [:stack, :input],
      slots: [],
      props: [
        Prop.new(
          name: :gap,
          values: ["0", "xs", "sm", "md", "lg", "xl", "2xl", "3xl"],
          default: "lg",
          doc: "The space between children on the shared `--fl-spacing-*` scale.
            `0` joins them with no gap. `lg` is the default form rhythm;
            raise it for a group that separates sections."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-field-group-gap",
          default: "var(--fl-spacing-lg)",
          doc: "The space between fields; the `gap` prop sets it from the spacing scale.
            With `legend`, it is also the distance from the legend to the first field."
        )
      ]
    }
  end

  # The gap scale; lg is the root default, so it needs no rule.
  defp field_group_blocks do
    [
      Block.gap_scale("--fl-field-group-gap", ~w(0 xs sm md xl 2xl 3xl),
        selector: ~s([{marker}][data-field_group][data-gap="{value}"])
      )
    ]
  end
end
