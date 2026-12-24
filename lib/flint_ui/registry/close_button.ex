defmodule FlintUI.Registry.CloseButton do
  @moduledoc false

  alias FlintUI.Registry.{Attr, Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :close_button,
      base: FlintUI.Base.CloseButton,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add close_button",
      css: "styled/close_button.css",
      blocks: close_button_blocks(),
      tokens: [:color, :radius, :control, :duration, :ease],
      content_attrs: [
        Attr.new(
          name: :icon,
          type: :string,
          default: "fl-icon-close",
          fills_content: true,
          doc:
            "The close icon class. The styled wrapper renders it unless the default slot supplies replacement content.
            Defaults to the `close` semantic alias."
        )
      ],
      props: [
        Prop.new(
          name: :size,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "xs",
          doc:
            "The square hit target and icon scale. The default `xs` fits a dialog or drawer header."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-close-button-size",
          default: "var(--fl-control-height-xs)",
          doc: "The square hit target. The surrounding surface can override it."
        ),
        Var.new(
          name: "--fl-close-button-icon-size",
          default: "var(--fl-control-icon-md)",
          doc: "The icon box inside the button. The `size` prop sets the scale."
        )
      ]
    }
  end

  # The size scale; there is no xs step.
  defp close_button_blocks do
    [
      Block.new(
        prop: :size,
        values: ~w(sm md lg xl),
        rules: [
          %{
            selector: ~s([{marker}][data-size="{value}"]),
            declarations: [
              {"--fl-close-button-size", "var(--fl-control-height-{value})"},
              {"--fl-close-button-icon-size", "var(--fl-control-icon-{value})"}
            ]
          }
        ]
      )
    ]
  end
end
