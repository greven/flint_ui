defmodule FlintUI.Styled.ScrollArea do
  @moduledoc false

  alias FlintUI.Styled.{Entry, Prop, Var}

  def entry do
    %Entry{
      name: :scroll_area,
      base: FlintUI.Base.ScrollArea,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add scroll_area",
      css: "styled/scroll_area.css",
      tokens: [:color, :radius, :spacing, :duration, :ease],
      dependencies: [],
      slots: [],
      props: [
        Prop.new(
          name: :orientation,
          values: ["vertical", "horizontal", "both"],
          default: "vertical",
          doc: "The scrolling axes. Use `both` for content that overflows in two directions."
        ),
        Prop.new(
          name: :visibility,
          values: ["hover", "scroll", "always", "native"],
          default: "hover",
          doc:
            "When the overlay scrollbars are shown. `native` keeps the browser scrollbars on every device."
        ),
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          allow_custom: true,
          type: :any,
          doc:
            "The scrollbar thickness, from `xs` to `xl`, or a number of pixels converted to rem."
        ),
        Prop.new(
          name: :color,
          values: ["neutral", "info", "success", "warning", "danger", "primary", "secondary"],
          default: "neutral",
          allow_custom: true,
          doc: "The thumb color: a theme role, a palette hue, or a raw CSS color."
        ),
        Prop.new(
          name: :fade,
          values: [true, false],
          default: false,
          doc: "Whether hidden edges fade out with a mask."
        )
      ],
      content_attrs: [],
      vars: [
        Var.new(
          name: "--fl-scroll-area-size",
          default: "var(--fl-spacing-md)",
          doc: "The thickness of the scrollbars. The `size` prop sets it."
        ),
        Var.new(
          name: "--fl-scroll-area-thumb",
          default: "var(--fl-tone, var(--fl-color-border-strong))",
          doc: "The thumb fill. The `color` prop or a raw color sets it."
        ),
        Var.new(
          name: "--fl-scroll-area-track",
          default: "transparent",
          doc: "The track fill behind the thumb."
        ),
        Var.new(
          name: "--fl-scroll-area-fade-size",
          default: "var(--fl-spacing-xl)",
          doc: "The length of each overflow fade when `fade` is true."
        )
      ],
      color_vars: [fill: "--fl-scroll-area-thumb"]
    }
  end
end
