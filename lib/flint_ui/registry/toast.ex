defmodule FlintUI.Registry.Toast do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :toast,
      base: FlintUI.Base.Toast,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add toast",
      css: "styled/toast.css",
      tokens: [:color, :radius, :font, :shadow, :spacing, :duration, :ease],
      dependencies: [:icon, :close_button],
      related: [{:toaster, nav: true}],
      props: [
        Prop.new(
          name: :variant,
          values: ~w(surface soft outline solid),
          default: "surface",
          doc:
            "The surface treatment. `surface` is the raised neutral card with an intent-colored icon and edge,
            `soft` tints the surface with the intent color, `outline` keeps the tint with the full-strength intent
            edge, and `solid` fills the toast with the intent color."
        ),
        Prop.new(
          name: :color,
          values: ~w(neutral info success warning danger primary),
          default: nil,
          allow_custom: true,
          doc: "The theme color the variant is built from, a palette hue such as `pink` or `cyan`,
            or a raw CSS color such as `#1D72FE` for a one-off accent.
            Defaults to the `intent` when set, otherwise `neutral`."
        ),
        Prop.new(
          name: :spacing,
          values: ~w(sm md lg),
          default: "md",
          doc: "The internal spacing of the toast."
        ),
        Prop.new(
          name: :shadow,
          values: [true, false],
          default: true,
          doc: "Draws the toast's outer elevation."
        )
      ],
      content_attrs: [
        Attr.new(
          name: :show_icon,
          type: :boolean,
          default: nil,
          doc:
            "Auto by default: hidden on `surface`, where the accent edge carries the intent,
            and shown as the compact intent icon on `soft`, `outline`, and `solid`. Pass `true` to show it
            (`surface` renders it as a large solid intent badge) or `false` to hide it on every variant.
            An explicit `:icon` slot always renders."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-toast-color",
          default: "var(--fl-color-inverted)",
          doc: "The accent, the solid fill, and the source for tinted surfaces and borders."
        ),
        Var.new(
          name: "--fl-toast-color-content",
          default: "var(--fl-color-text-inverted)",
          doc: "The label color on the solid fill."
        ),
        Var.new(
          name: "--fl-toast-text",
          default: "var(--fl-color-text)",
          doc: "The label color on the neutral surface and tinted variants."
        ),
        Var.new(
          name: "--fl-toast-soft",
          default: "color-mix(in oklab, var(--fl-toast-color) 10%, var(--fl-color-surface))",
          doc:
            "The tinted surface behind soft and outline toasts; roles map it to the role's `-soft` token."
        ),
        Var.new(
          name: "--fl-toast-soft-border",
          default:
            "color-mix(in oklab, var(--fl-toast-color) var(--fl-border-strength-soft), var(--fl-color-surface))",
          doc:
            "The faint matching border for soft toasts; roles map it to the role's `-soft-border` token.
            Outline uses the full role edge instead."
        )
      ],
      color_vars: [
        fill: "--fl-toast-color",
        on_fill: "--fl-toast-color-content",
        on_text: "--fl-toast-text"
      ]
    }
  end
end
