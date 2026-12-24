defmodule FlintUI.Base.PageSection do
  @moduledoc """
  A named region of a page with a heading and an optional action row.

  A page section groups one topic: a heading, an optional description, optional
  actions, and the content that belongs to them. It renders a `section` element
  named by its title, so assistive technology can announce it as a region and a
  long page can be navigated by its landmarks.

      <FlintUI.Base.page_section title="Recent orders" description="The last seven days.">
        <:actions>
          <FlintUI.Base.button size="sm">Export</FlintUI.Base.button>
        </:actions>

        ...
      </FlintUI.Base.page_section>

  Use it inside a page content region for the page's top-level regions. It also
  works inside a card body, a drawer, or a modal, because the contract is a
  named region rather than a page role; the name reflects its main use. Use
  `FlintUI.Base.page_header` for the page's own header, and a plain stack or
  container when the grouping does not carry a heading.

  ## Heading level

  `title_as` chooses the heading element and defaults to `h2`, which is right
  for a top-level region under the page's `h1`. Use `h3` for a section nested
  inside a section, and keep `h1` for the page header.

  ## Headline

  `headline` renders a short label above the title, such as a category, a
  workspace, or a step. It is ordinary text, not a heading, so the title keeps
  naming the region; keep it short and let the title carry the topic.

  ## Actions

  `:actions` renders at the inline end of the heading row, opposite the heading.
  Keep the actions related to the region, such as "Export" or "View all"; the
  section does not label them, so give icon-only controls an accessible name.
  Set the styled component's `justify` to `start` when the action belongs to the
  title, such as a hover anchor, so it stays beside the heading.

  ## Orientation

  The styled component stacks the heading row above the content. Set
  `orientation="horizontal"` to put the text beside the content in two columns,
  which suits settings pages and split panels; it stacks back to one column
  below the `md` breakpoint. The heading still comes first in the DOM, so the
  reading order does not change.

  ## Leading

  `:leading` puts an icon, an avatar, or another small mark before the heading.
  The section does not label it or size it; pass the component that already
  carries that meaning, and keep it decorative unless it adds information.

  ## Accessibility

  The root is a `section` whose `aria-labelledby` points at its title, so it is
  a named region in the landmark list. Because the name comes from the title,
  the title stays in the heading outline as well. A section without a heading is
  not a region worth announcing; if the grouping has no name, use a container or
  a stack instead.

  Keep the visual order the same as the reading order: the heading row comes
  first, then the content. `headline` and `:leading` sit before the title but
  stay outside the heading outline, so they never compete with the region's
  name.

  ## Theming

  The theme styles the parts through their `data-part` hooks. The component
  variables cover the gap and the title size; for a value they do not expose,
  such as the title's line height or tracking, target the part in the app
  stylesheet:

      .app-section [data-part="title"] {
          line-height: 1.2;
          letter-spacing: normal;
      }

  The part hooks are the public anatomy and stay stable; the theme itself is
  built from them.

  ## Keyboard

  The page section adds no keyboard interaction. Keyboard behavior comes from
  the content inside it, including any focusable actions.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "id", value: "string", doc: "Unique component DOM id. Generated when omitted."},
        %{name: "[data-element]", value: "page_section", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "The named region, a `section` element."},
        %{
          name: "aria-labelledby",
          value: "string",
          doc: "Points at the title part, so the section is a named landmark."
        }
      ],
      header: [
        %{
          name: "[data-part]",
          value: "header",
          doc: "The row that holds the leading mark, the heading, and the actions."
        }
      ],
      leading: [
        %{
          name: "[data-part]",
          value: "leading",
          doc: "An optional icon or avatar before the heading."
        }
      ],
      heading: [
        %{
          name: "[data-part]",
          value: "heading",
          doc: "The heading column: headline, title, and description."
        }
      ],
      headline: [
        %{name: "[data-part]", value: "headline", doc: "The short label above the title."}
      ],
      title: [
        %{
          name: "id",
          value: "string",
          doc: "The generated id the root's `aria-labelledby` points at."
        },
        %{
          name: "[data-part]",
          value: "title",
          doc: "The title element, whose tag comes from `title_as`."
        }
      ],
      description: [
        %{
          name: "[data-part]",
          value: "description",
          doc: "The supporting description below the title."
        }
      ],
      actions: [
        %{
          name: "[data-part]",
          value: "actions",
          doc: "The action region at the inline end of the header row."
        }
      ],
      body: [
        %{name: "[data-part]", value: "body", doc: "The region's content, below the header row."}
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :page_section,
      type: :layout,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    id = assigns.id || FlintUI.API.use_id("fl-page-section")
    # The title id names the landmark, so it is generated on its own rather than
    # derived from the region id: an authored id such as `usage` must not collide
    # with an element the caller names `usage-title`.
    title_id = FlintUI.API.use_id("fl-page-section-title")

    %{
      root: %{
        "id" => id,
        "data-element" => "page_section",
        "data-part" => "root",
        "aria-labelledby" => title_id
      },
      header: %{"data-part" => "header"},
      leading: %{"data-part" => "leading"},
      heading: %{"data-part" => "heading"},
      headline: %{"data-part" => "headline"},
      title: %{"id" => title_id, "data-part" => "title"},
      description: %{"data-part" => "description"},
      actions: %{"data-part" => "actions"},
      body: %{"data-part" => "body"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :id,
        type: :string,
        default: nil,
        doc: "Unique component DOM id. Generated when omitted."
      },
      %{name: :title, type: :string, required: true, doc: "The region's heading text."},
      %{
        name: :title_as,
        type: :string,
        values: ~w(h2 h3 h4 h5 h6),
        default: "h2",
        doc: "The heading element for the title. Keep `h2` for a top-level region,
          use `h3` for a section nested inside another section."
      },
      %{
        name: :headline,
        type: :string,
        default: nil,
        doc: "A short label above the title, such as a category or a step."
      },
      %{
        name: :description,
        type: :string,
        default: nil,
        doc: "Supporting text rendered under the title."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :leading,
        doc: "An optional icon or avatar before the heading.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the leading region."}]
      },
      %{
        name: :actions,
        doc: "Actions in the heading row. The styled component's `justify` decides whether
          they sit opposite the heading or beside it.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the actions region."}]
      },
      %{
        name: :inner_block,
        required: true,
        doc: "The region's content, rendered below the header row."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <section {@rest} {@flint_parts[:root]}>
      <div {@flint_parts[:header]}>
        <div :if={@leading != []} {@flint_parts[:leading]} class={slot_class(@leading)}>
          {render_slot(@leading)}
        </div>

        <div {@flint_parts[:heading]}>
          <p :if={@headline not in [nil, ""]} {@flint_parts[:headline]}>{@headline}</p>

          <.dynamic_tag tag_name={@title_as} {@flint_parts[:title]}>{@title}</.dynamic_tag>

          <p :if={@description not in [nil, ""]} {@flint_parts[:description]}>{@description}</p>
        </div>

        <div :if={@actions != []} {@flint_parts[:actions]} class={slot_class(@actions)}>
          {render_slot(@actions)}
        </div>
      </div>

      <div {@flint_parts[:body]}>{render_slot(@inner_block)}</div>
    </section>
    """
  end

  defp slot_class([entry | _]), do: Map.get(entry, :class)
  defp slot_class(_), do: nil
end
