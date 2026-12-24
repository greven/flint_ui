defmodule FlintUI.Registry.Flag do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :flag,
      base: FlintUI.Base.Flag,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add flag",
      css: "styled/flag.css",
      blocks: flag_blocks(),
      tokens: [:color, :flag, :radius, :shadow],
      slots: [],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          allow_custom: true,
          type: :any,
          doc:
            "The flag width, from `xs` to `xl`, or a number of pixels converted to rem (`40` becomes `2.5rem`).
            Height follows the flag's aspect ratio: 4:3 for `regular`, 1:1 for `square` and `round`."
        ),
        Prop.new(
          name: :radius,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "xs",
          doc:
            "The corner radius from the shared radius scale. `round` always uses a full radius."
        ),
        Prop.new(
          name: :overlay,
          values: ["none", "linear", "wave"],
          default: "none",
          doc: "An optional decorative overlay across the flag."
        ),
        Prop.new(
          name: :border,
          values: [true, false],
          default: false,
          doc: "Adds a subtle inset border. Useful on light flags and photo surfaces."
        ),
        Prop.new(
          name: :shadow,
          values: [true, false],
          default: false,
          doc: "Adds the shared small elevation shadow."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-flag-size",
          default: "var(--fl-flag-size-md)",
          doc: "The flag width. Set by `size`; a numeric `size` writes this input directly.
            Height comes from the flag's aspect ratio."
        )
      ]
    }
  end

  # The flag size scale follows the flag size tokens. The radius scale is a
  # literal scale on the border-radius property directly (xs is the root
  # default and needs no rule).
  defp flag_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(xs sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"--fl-flag-size", "var(--fl-flag-size-{value})"}]
          }
        ]
      ),
      Block.new(
        prop: :radius,
        values: ~w(none sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-radius="{value}"]),
            declarations: [{"border-radius", "0.375rem"}]
          }
        ],
        overrides: %{
          "none" => [{"border-radius", "0"}],
          "sm" => [{"border-radius", "0.25rem"}],
          "lg" => [{"border-radius", "0.5rem"}],
          "xl" => [{"border-radius", "0.75rem"}]
        }
      )
    ]
  end
end
