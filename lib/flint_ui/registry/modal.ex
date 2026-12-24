defmodule FlintUI.Registry.Modal do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :modal,
      base: FlintUI.Base.Modal,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add modal",
      css: "styled/modal.css",
      blocks: modal_blocks(),
      tokens: [:color, :radius, :spacing, :duration, :ease],
      slots: [],
      props: [
        Prop.new(
          name: :size,
          values: ~w(sm md lg xl full),
          default: "md",
          doc:
            "The maximum width of the dialog. `full` fills the available viewport width while keeping the edge gutter."
        ),
        Prop.new(
          name: :placement,
          values: ~w(center top bottom left right),
          default: "center",
          doc:
            "Where the dialog sits in the viewport. Edge placements keep the same gutter and stay centered on the other axis."
        ),
        Prop.new(
          name: :backdrop,
          values: ~w(dim blur none),
          default: "dim",
          doc: "The backdrop treatment. `dim` darkens the page, `blur` darkens it through a blur
            filter, and `none` leaves it visible while the browser keeps it inert."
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
          default: "divided",
          forwarded_to: :card,
          doc:
            "How the card surface sets its header, body, and footer apart. `divided` draws hairlines,
            and the `separated` values tint the bands, so `separated-footer` gives the actions a tinted footer."
        ),
        Prop.new(
          name: :spacing,
          values: ~w(xs sm md lg xl),
          default: "md",
          forwarded_to: :card,
          doc:
            "The internal spacing of the card surface. It sets the header, body, and footer inset and the gap between regions."
        ),
        Prop.new(
          name: :footer_layout,
          values: ["inline", "between", "stack"],
          default: "inline",
          forwarded_to: :card,
          doc:
            "How the footer actions are laid out. `inline` keeps them at the inline end; `between`
            keeps them inline and spreads them across the footer, first at the start and last at the end;
            `stack` puts each action on its own full-width line, primary first.
            The last action slot stays the primary action: stacked,
            it renders on top."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-modal-max-width",
          default: "32rem",
          doc: "The maximum dialog width. The `size` prop sets it."
        ),
        Var.new(
          name: "--fl-modal-gutter",
          default: "var(--fl-spacing-lg)",
          doc: "The minimum space between the dialog and the viewport edge.
            It also caps the dialog height."
        ),
        Var.new(
          name: "--fl-modal-backdrop",
          default: "light-dark(rgb(0 0 0 / 0.35), rgb(0 0 0 / 0.55))",
          doc: "The backdrop color behind the dialog."
        )
      ],
      dependencies: [:card, :icon],
      related: [:alert, :popover]
    }
  end

  # The size scale is a literal max-width scale.
  defp modal_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(sm md lg xl full),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [{"--fl-modal-max-width", "32rem"}]
          }
        ],
        overrides: %{
          "sm" => [{"--fl-modal-max-width", "24rem"}],
          "lg" => [{"--fl-modal-max-width", "42rem"}],
          "xl" => [{"--fl-modal-max-width", "56rem"}],
          "full" => [{"--fl-modal-max-width", "100%"}]
        }
      )
    ]
  end
end
