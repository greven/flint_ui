defmodule FlintUI.Base.PageHeader do
  @moduledoc """
  A local page header for the top of a main region.

  A page header belongs to a page (not the site): it carries the page title,
  an optional description, headline, actions, tabs, and metadata. It renders
  a `header` element by default.

      <FlintUI.Base.page_header
        title="Dashboard"
        description="Everything happening in your workspace today."
      >
        <:actions>
          <FlintUI.Base.button>New project</FlintUI.Base.button>
        </:actions>
      </FlintUI.Base.page_header>

  ## Content Regions

  `:headline` renders above the title, `:leading` sits before the heading in
  the title row (for a mobile menu button or a back control), `:actions` sits at
  the inline end of the title row, `:meta` renders under the description, and
  `:tabs` spans the full width below the row. Each slot is optional. A
  description or metadata makes the heading column taller than the title, so the
  styled component's `align` keeps the actions on the title line instead of
  centring them against the whole column.

  ## Page padding

  The header owns its block rhythm: `--fl-page-header-padding-block` pads
  above and below the title row as part of the bar's own anatomy, inside the
  padding `main` gives the content region. Inline padding comes from the
  ancestor, so render the header as a sibling of `page_content` inside the
  shell's `main` and the title stays flush with the content without either
  component padding inline. Inside a shell the `main` region pads all four
  sides with the responsive `--fl-gutter`; set
  `--fl-shell-main-padding-inline: 0` on the shell when a `container` inside
  `main` supplies the inline padding instead, so the gutter is not applied
  twice.

  ## Title Level

  `title_as` chooses the heading element. It defaults to `h1`, which is right
  for a page. Set `h2` when the page header is nested under another `h1`, or
  pass `as="div"` when the surrounding page already provides a `header`
  landmark and this region should not add another one.

  The root carries the level as `data-title-as`, and the styled theme scales
  the title, description, and headline type down with it: `h1` keeps the
  display size, and each lower level steps down the type scale and tightens
  the gaps one spacing step, so a nested header reads as subordinate to the
  page title. The leading and actions controls keep their own size.

  ## Accessibility

  The root is the element chosen by `as`, a `header` by default. A `header`
  inside `main`, `section`, or `article` is not the page banner. The title is a
  real heading element, so it joins the document outline; choose `title_as` to
  keep that outline correct.

  Each slot is a plain region. Put a `headline` landmark or a `tabs` widget
  inside the matching slot; the page header does not add roles or labels to its
  children.

  ## Theming

  The theme styles the parts through their `data-part` hooks. Reach for a
  component variable first, such as `--fl-page-header-padding-block`; when the
  theme does not expose a value, target the part in the app stylesheet. The
  text sizes override through classes: `title_class` and `description_class`
  land on the title and description parts, and the `fl-text-*` utilities set
  the size with its paired line-height. Utilities live in a layer after the
  component layer, so they win over every level's rules:

      <.page_header title="Dashboard" title_class="fl-text-2xl" />

  Off-scale values still target the part in unlayered app CSS, which beats the
  component layer:

      .app-page-header [data-part="title"] {
          font-size: 2.25rem;
          line-height: 2.5rem;
      }

  The part hooks are the public anatomy and stay stable; the theme itself is
  built from them.

  ## Keyboard

  The page header adds no keyboard interaction. Focusable content in the slots
  keeps its own behavior. A sticky header stays in the tab order in the same
  DOM position as a static one.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "id", value: "string", doc: "Unique component DOM id. Generated when omitted."},
        %{name: "[data-element]", value: "page_header", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the page header root."},
        %{
          name: "[data-title-as]",
          value: "\"h1\" | \"h2\" | \"h3\" | \"h4\" | \"h5\" | \"h6\"",
          doc:
            "The title heading level, from `title_as`; the styled theme scales the text parts with it."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "An optional accessible name for the header landmark."
        }
      ],
      headline: [
        %{
          name: "[data-part]",
          value: "headline",
          doc: "The region above the title that holds the headline."
        }
      ],
      row: [
        %{
          name: "[data-part]",
          value: "row",
          doc: "The title row that holds the heading and actions."
        }
      ],
      leading: [
        %{
          name: "[data-part]",
          value: "leading",
          doc: "An optional control before the heading, such as a mobile menu or back button."
        }
      ],
      heading: [
        %{
          name: "[data-part]",
          value: "heading",
          doc: "The heading column: title, description, and metadata."
        }
      ],
      title: [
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
      meta: [
        %{
          name: "[data-part]",
          value: "meta",
          doc: "The metadata region below the description, such as badges or status."
        }
      ],
      actions: [
        %{
          name: "[data-part]",
          value: "actions",
          doc: "The action region at the inline end of the title row."
        }
      ],
      tabs: [
        %{
          name: "[data-part]",
          value: "tabs",
          doc: "The full-width region below the title row, normally a tabs component."
        }
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :page_header,
      type: :layout,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    id = assigns.id || FlintUI.API.use_id("fl-page-header")

    %{
      root: %{
        "id" => id,
        "data-element" => "page_header",
        "data-part" => "root",
        "data-title-as" => assigns.title_as,
        "aria-label" => assigns.aria_label
      },
      headline: %{"data-part" => "headline"},
      row: %{"data-part" => "row"},
      leading: %{"data-part" => "leading"},
      heading: %{"data-part" => "heading"},
      title: %{"data-part" => "title", "class" => assigns.title_class},
      description: %{"data-part" => "description", "class" => assigns.description_class},
      meta: %{"data-part" => "meta"},
      actions: %{"data-part" => "actions"},
      tabs: %{"data-part" => "tabs"}
    }
    |> drop_nil()
  end

  defp drop_nil(attrs) do
    attrs
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Map.new()
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :as,
        type: :string,
        default: "header",
        doc:
          "The root element. A local page header is a `header`; use `div` when the surrounding page already
          has a banner and this region should not add a header element."
      },
      %{
        name: :id,
        type: :string,
        default: nil,
        doc: "Unique component DOM id. Generated when omitted."
      },
      %{name: :title, type: :string, required: true, doc: "The page title."},
      %{
        name: :title_as,
        type: :string,
        values: ~w(h1 h2 h3 h4 h5 h6),
        default: "h1",
        doc:
          "The heading element for the title, mirrored on the root as `data-title-as`. Keep `h1` for a page; use `h2` when the header is nested under another `h1`. The styled theme scales the text type down with the level."
      },
      %{
        name: :title_class,
        type: :any,
        default: nil,
        doc:
          "Additional classes for the title part, such as an `fl-text-*` utility to override its size."
      },
      %{
        name: :description,
        type: :string,
        default: nil,
        doc: "Supporting text rendered under the title."
      },
      %{
        name: :description_class,
        type: :any,
        default: nil,
        doc:
          "Additional classes for the description part, such as an `fl-text-*` utility to override its size."
      },
      %{
        name: :aria_label,
        type: :string,
        default: nil,
        doc:
          "An optional accessible name for the header landmark. Leave it empty when the page provides its own name."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :headline,
        doc: "The region above the title, normally a sentance or a breadcrumbs component.",
        attrs: [
          %{name: :class, type: :any, doc: "Additional classes for the headline region."}
        ]
      },
      %{
        name: :leading,
        doc: "An optional control before the heading in the title row.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the leading region."}]
      },
      %{
        name: :actions,
        doc: "Actions at the inline end of the title row.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the actions region."}]
      },
      %{
        name: :meta,
        doc: "Metadata under the description, such as badges or a status.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the metadata region."}]
      },
      %{
        name: :tabs,
        doc: "A full-width region below the title row, normally a tabs component.",
        attrs: [%{name: :class, type: :any, doc: "Additional classes for the tabs region."}]
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      <div :if={@headline != []} {@flint_parts[:headline]} class={slot_class(@headline)}>
        {render_slot(@headline)}
      </div>

      <div {@flint_parts[:row]}>
        <div :if={@leading != []} {@flint_parts[:leading]} class={slot_class(@leading)}>
          {render_slot(@leading)}
        </div>

        <div {@flint_parts[:heading]}>
          <.dynamic_tag tag_name={@title_as} {@flint_parts[:title]}>{@title}</.dynamic_tag>

          <p :if={@description not in [nil, ""]} {@flint_parts[:description]}>{@description}</p>

          <div :if={@meta != []} {@flint_parts[:meta]} class={slot_class(@meta)}>
            {render_slot(@meta)}
          </div>
        </div>

        <div :if={@actions != []} {@flint_parts[:actions]} class={slot_class(@actions)}>
          {render_slot(@actions)}
        </div>
      </div>

      <div :if={@tabs != []} {@flint_parts[:tabs]} class={slot_class(@tabs)}>
        {render_slot(@tabs)}
      </div>
    </.dynamic_tag>
    """
  end

  defp slot_class([entry | _]), do: Map.get(entry, :class)
  defp slot_class(_), do: nil
end
