defmodule FlintUI.Registry.Toaster do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :toaster,
      base: FlintUI.Base.Toaster,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add toaster",
      css: "styled/toaster.css",
      tokens: [:color, :font, :spacing, :radius, :shadow, :duration, :ease],
      dependencies: [:toast],
      related: [:toast],
      props: [
        Prop.new(
          name: :position,
          values: ~w(top-start top-center top-end bottom-start bottom-center bottom-end),
          default: "top-end",
          doc:
            "The viewport anchor of the stack. Positions are logical, so `start` and `end` follow writing direction.
            Top positions put the newest toast at the edge; bottom positions do the same at the bottom."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :offset,
          type: :integer,
          default: 0,
          doc:
            "The gap in pixels between the stack and the viewport edges. `0` uses the theme default (`1rem`)."
        ),
        Attr.new(
          name: :width,
          type: :string,
          default: nil,
          doc: "The stack's maximum inline size as a CSS length, such as `\"28rem\"`.
            Defaults to `22rem` and is always capped by the viewport."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-toaster-offset",
          default: "1rem",
          doc: "The gap between the stack and the viewport edges. The `offset` attr sets it."
        ),
        Var.new(
          name: "--fl-toaster-width",
          default: "22rem",
          doc: "The stack's maximum inline size. The `width` attr sets it."
        ),
        Var.new(
          name: "--fl-toaster-gap",
          default: "var(--fl-spacing-sm)",
          doc: "The space between stacked toasts."
        ),
        Var.new(
          name: "--fl-toaster-stack-peek",
          default: "0.75rem",
          doc:
            "How far each older toast peeks out from behind the front one while the deck is idle.
            The fanned list uses `--fl-toaster-gap` instead."
        )
      ]
    }
  end
end
