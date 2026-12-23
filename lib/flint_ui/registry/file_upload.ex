defmodule FlintUI.Registry.FileUpload do
  @moduledoc false

  alias FlintUI.Registry.{Entry, Prop}

  def entry do
    %Entry{
      name: :file_upload,
      base: FlintUI.Base.FileUpload,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add file_upload",
      css: "styled/file_upload.css",
      primitives: [:field],
      tokens: [:color, :radius, :font, :spacing, :control, :field, :duration, :ease],
      related: [:input],
      props: [
        Prop.new(
          name: :size,
          primitive: :field,
          values: ["xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc: "The dropzone and file-row text size and padding, from the shared control scale."
        ),
        Prop.new(
          name: :radius,
          primitive: :field,
          values: ["none", "xs", "sm", "md", "lg", "xl"],
          default: "md",
          doc:
            "The corner radius of the dropzone and file rows, from `none` for square corners to `xl`, following the shared radius scale."
        )
      ]
    }
  end
end
