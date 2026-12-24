defmodule FlintUI.Registry.PageSection do
  @moduledoc false

  alias FlintUI.Registry.{Entry, Prop, Var}

  def entry do
    %Entry{
      name: :page_section,
      base: FlintUI.Base.PageSection,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add page_section",
      css: "styled/page_section.css",
      tokens: [:color, :font, :spacing],
      slots: [],
      props: [
        Prop.new(
          name: :orientation,
          values: ["vertical", "horizontal"],
          default: "vertical",
          doc:
            "Where the content sits relative to the heading row. `vertical` stacks the content below the row;
            `horizontal` puts the text beside the content in two columns, which stacks back to one
            column below the `md` breakpoint."
        ),
        Prop.new(
          name: :justify,
          values: ~w(between start),
          default: "between",
          doc:
            "Where the actions sit in the heading row. `between` puts them at the inline end, opposite the heading;
            `start` keeps them beside the heading, which suits a hover anchor or a single icon
            action that belongs to the title."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-page-section-gap",
          default: "var(--fl-spacing-lg)",
          doc: "The space between the header row and the content. In the horizontal orientation
            it is also the column gap."
        ),
        Var.new(
          name: "--fl-page-section-heading-gap",
          default: "var(--fl-spacing-xs)",
          doc: "The space between the title and its description."
        ),
        Var.new(
          name: "--fl-page-section-title-size",
          default: "var(--fl-font-size-lg)",
          doc: "The title's font size; the tag comes from `title_as`."
        ),
        Var.new(
          name: "--fl-page-section-columns",
          default: "minmax(14rem, 2fr) minmax(0, 3fr)",
          doc: "The two column tracks of the horizontal orientation above the `md` breakpoint:
            the text column first, the content column second."
        )
      ]
    }
  end
end
