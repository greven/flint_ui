defmodule FlintUI.Base.Container do
  @moduledoc """
  Centers content and caps its inline size.

  A container is a structural wrapper for the main content of a page or region.
  It adds a maximum inline size, centers itself with auto inline margins, and
  adds inline padding, so content keeps a readable measure on wide screens. The
  generated styled component sets the cap through `size`: a container token
  from `xs` to `9xl`, `fluid` for no cap, a number of pixels converted to rem,
  an arbitrary CSS length, or a map of breakpoint overrides.

      <FlintUI.Base.container>
        ...
      </FlintUI.Base.container>

  `as` chooses the element, so a page shell can render a `main`, a `section`, or
  an `article`. The headless component is the chosen element with the caller's
  attributes; it adds no role and no behavior.

  The generated wrapper inherits its cap from the page-level
  `--fl-container-size` and falls back to `6xl`. Its inline padding reads
  the framework's responsive `--fl-gutter` before falling back to
  `--fl-spacing-lg`. Set `--fl-container-size` on `:root` to align every unsized
  container with the rest of the page. Use `as="main"` for the page's main
  region and `as="section"` with a heading for one region of a larger page.

  ## Accessibility

  A container is a generic wrapper, so it has no implicit role and is not in the
  tab sequence. Its children keep their own semantics and keyboard behavior.

  Prefer the element that already carries the right semantics. `main` marks the
  page's primary content; use it once per document. A `section` needs an
  accessible name, either from a heading referenced by `aria-labelledby` or from
  `aria-label`. A container does not label the content inside it.

  Do not use a container only to add spacing or a visual boundary; use `Stack`
  for rhythm or a surface component when the grouping is meaningful. Keep the
  visual order the same as the reading order.

  ## Keyboard

  The container adds no keyboard interaction. Keyboard behavior comes from the
  content inside it.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "container", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "The centered, size-capped content region."}
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :container,
      type: :layout,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{root: %{"data-element" => "container", "data-part" => "root"}}
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :as,
        type: :string,
        default: "div",
        doc:
          "The HTML element to render the container as. Choose a block-level element that carries the
          grouping's meaning, such as `section`, `main`, or `article`."
      },
      %{
        name: :rest,
        type: :global,
        doc: "Additional HTML attributes. Pass `role`, `aria-labelledby`, or `aria-label`
          when the region needs an accessible name."
      }
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The container's content."}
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
