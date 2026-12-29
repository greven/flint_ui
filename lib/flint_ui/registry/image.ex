defmodule FlintUI.Registry.Image do
  @moduledoc false

  alias FlintUI.Registry.{Block, Entry, Prop, Var}

  def entry do
    %Entry{
      name: :image,
      base: FlintUI.Base.Image,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add image",
      css: "styled/image.css",
      tokens: [:radius],
      related: [:avatar],
      slots: [],
      props: [
        Prop.new(
          name: :fit,
          values: ~w(cover contain fill none scale-down),
          default: "cover",
          doc:
            "How the image fills its box when CSS sizes it differently from its intrinsic ratio (object-fit).
            `cover` crops to fill, `contain` letterboxes, and `fill` stretches. Only visible when a class or
            style gives the image a box that differs from its `width`/`height` ratio."
        ),
        Prop.new(
          name: :radius,
          values: ~w(none xs sm md lg xl),
          default: "none",
          doc:
            "The corner radius, from `none` for square corners to `xl`, following the shared radius scale.
            The root clips its parts to the radius."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-image-placeholder-blur",
          default: "16px",
          doc:
            "The blur radius of the loading placeholder. Raise it for a frostier placeholder or set it to `0px`
            to rely on the low-resolution upscale alone."
        )
      ],
      blocks: image_blocks()
    }
  end

  # The object-fit values map straight onto the prop values, and the radius
  # scale follows the shared tokens (all six steps; the root default is none).
  defp image_blocks do
    [
      Block.new(
        prop: :fit,
        values: ~w(cover contain fill none scale-down),
        rules: [
          %{
            selector: ~s([{marker}][data-fit="{value}"] [data-part="image"]),
            declarations: [{"object-fit", "{value}"}]
          }
        ]
      ),
      Block.radius("--_image-radius", ~w(none xs sm md lg xl))
    ]
  end
end
