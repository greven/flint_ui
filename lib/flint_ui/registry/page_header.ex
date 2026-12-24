defmodule FlintUI.Registry.PageHeader do
  @moduledoc false

  alias FlintUI.Registry.{Entry, Prop, Var}

  def entry do
    %Entry{
      name: :page_header,
      base: FlintUI.Base.PageHeader,
      target: "lib/my_app_web/components.ex",
      install: "mix flint.add page_header",
      css: "styled/page_header.css",
      tokens: [:color, :font, :spacing, :duration, :ease],
      slots: [],
      props: [
        Prop.new(
          name: :sticky,
          values: [true, false],
          default: true,
          doc: "Whether the header sticks to the top of its scroll container.
            Set `--fl-page-header-offset` when a shell header sits above it,
            and set this to false when the page header should scroll away."
        ),
        Prop.new(
          name: :surface,
          values: ~w(solid transparent),
          default: "solid",
          doc:
            "The header fill. `solid` paints `--fl-page-header-surface` so a sticky header covers the content behind it;
            `transparent` lets the main surface show through."
        ),
        Prop.new(
          name: :outline,
          values: [true, false],
          default: true,
          doc: "Draws the bottom hairline. Set `--fl-page-header-border` to change its color."
        ),
        Prop.new(
          name: :align,
          values: ~w(center start),
          default: "center",
          doc:
            "How the actions line up with the heading. `center` centres them against the heading column,
            which suits a single-line title; `start` pins them to the top of the row, so they line up
            with the title when the header has a description or metadata."
        )
      ],
      vars: [
        Var.new(
          name: "--fl-page-header-surface",
          default: "var(--fl-color-surface)",
          doc: "The header fill while `surface` is `solid`."
        ),
        Var.new(
          name: "--fl-page-header-border",
          default: "var(--fl-color-border)",
          doc: "The bottom hairline color."
        ),
        Var.new(
          name: "--fl-page-header-padding-inline",
          default: "var(--fl-page-padding-inline, var(--fl-spacing-lg))",
          doc:
            "The inline padding of the header. It reads the page-level `--fl-page-padding-inline` first, so the header stays
            aligned with the page content region; set this variable to override the header alone."
        ),
        Var.new(
          name: "--fl-page-header-padding-block",
          default: "var(--fl-spacing-md)",
          doc: "The block padding of the header."
        ),
        Var.new(
          name: "--fl-page-header-offset",
          default: "0px",
          doc: "The sticky offset from the top of the scroll container."
        )
      ],
      related: [:header, :breadcrumbs, :tabs]
    }
  end
end
