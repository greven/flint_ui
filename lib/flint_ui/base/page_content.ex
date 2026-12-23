defmodule FlintUI.Base.PageContent do
  @moduledoc """
  The block region under a page header.

  A page content region holds everything below a page header: sections, cards,
  lists, and the forms or tables they contain. It carries the page's block and
  inline padding, spaces its top-level regions with a consistent gap, and fills
  the shell's main region in app layout. It adds no landmark of its own, so it
  normally sits inside the `main` element that `FlintUI.Base.shell` renders.

      <FlintUI.Base.shell>
        <:header><FlintUI.Base.header>...</FlintUI.Base.header></:header>

        <FlintUI.Base.page_header title="Reports" />

        <FlintUI.Base.page_content>
          ...
        </FlintUI.Base.page_content>
      </FlintUI.Base.shell>

  Use `FlintUI.Base.container` instead when the content needs a narrower measure and
  no page-level alignment: a container caps and centers a region anywhere. A
  page content region is the page's own body, so it stays flush with the page
  header and lets the sections inside choose their own width.

  ## Page padding

  The inline padding follows `--fl-page-padding-inline`, which the page header
  also reads. Set that variable once on an ancestor of both, such as the shell
  or the element that wraps the header and the content, and the title and the
  content stay aligned across breakpoints. Each component keeps its own
  override for the cases that need one:

      <div style="--fl-page-padding-inline: 2.5rem">
        <FlintUI.Base.page_header title="Reports" />
        <FlintUI.Base.page_content>...</FlintUI.Base.page_content>
      </div>

  `--fl-page-content-padding-inline` and `--fl-page-content-padding-block` set
  the content's padding directly. Set them on the region itself, through
  `style` or a class: the region declares them, so a value inherited from an
  ancestor does not reach it. Set the inline one to `0` when a container inside
  the region should supply the inline padding instead, so the page does not
  double it.

  Inside a shell, the main region already pads with the framework's responsive
  `--fl-gutter`; set `--fl-shell-main-padding-inline: 0` on the shell, or
  `--fl-page-content-padding-inline: 0` here, so the gutter is not applied
  twice.

  ## Rhythm

  The region is a column with `gap`, which defaults to `xl`. Use `gap` for the
  space between top-level regions, and a stack inside one region when its own
  children need a different rhythm.

  ## App layout

  In the shell's `app` layout the main region already scrolls. The region does
  not add a scroll container, so a sticky element inside it keeps working; it
  only stretches to fill a flex parent.

  ## Accessibility

  The region is a generic container, so it has no role and is not a landmark.
  The surrounding `main` from the shell names the page; if the page has no
  shell, render this region with `as="main"` or wrap it in a `main`. A region
  is not a `section`: it has no name, and the named regions inside it are the
  ones worth passing to assistive technology.

  ## Keyboard

  The page content region adds no keyboard interaction. Keyboard behavior comes
  from the content inside it.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "page_content", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "The page's block region below the page header."
        }
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :page_content,
      type: :layout,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{root: %{"data-element" => "page_content", "data-part" => "root"}}
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :as,
        type: :string,
        default: "div",
        doc:
          "The HTML element to render the region as. Use `main` when the page has no shell to supply the landmark."
      },
      %{
        name: :rest,
        type: :global,
        doc: "Additional HTML attributes, such as a `class` or a data attribute."
      }
    ],
    slots: [
      %{
        name: :inner_block,
        required: true,
        doc: "The page's top-level regions: sections, cards, lists, and their content."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      {render_slot(@inner_block)}
    </.dynamic_tag>
    """
  end
end
