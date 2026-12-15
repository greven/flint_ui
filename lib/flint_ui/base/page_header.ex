defmodule FlintUI.Base.PageHeader do
  @moduledoc """
  A local page header for the top of a main region.

  A page header belongs to a page, not to the site: it carries the page title,
  an optional description, breadcrumbs, actions, tabs, and metadata. It renders
  a `header` element, so when it sits inside `main` it is not the document's
  banner landmark.

      <FlintUI.page_header
        title="Dashboard"
        description="Everything happening in your workspace today."
      >
        <:actions>
          <FlintUI.button>New project</FlintUI.button>
        </:actions>
      </FlintUI.page_header>

  Use the site `FlintUI.header` for the global brand, navigation, and account
  bar. A page header is a different region: it sits inside the page body and
  names the page.

  ## Content regions

  `:breadcrumbs` renders above the title, `:leading` sits before the heading in
  the title row (for a mobile menu button or a back control), `:actions` sits at
  the inline end of the title row, `:meta` renders under the description, and
  `:tabs` spans the full width below the row. Each slot is optional. A
  description or metadata makes the heading column taller than the title, so the
  styled component's `align` keeps the actions on the title line instead of
  centring them against the whole column.

  ## Page padding

  The inline padding follows `--fl-page-padding-inline`, which the page content
  region also reads. Set that variable once on an ancestor of both, such as the
  shell, and the title and the content stay aligned across breakpoints.
  `--fl-page-header-padding-inline` overrides it for the header alone.

  Inside a shell, the main region also pads with the framework's responsive
  `--fl-gutter`; set `--fl-shell-main-padding-inline: 0` on the shell when the
  page header and content own the page padding.

  ## Title level

  `title_as` chooses the heading element. It defaults to `h1`, which is right
  for a page. Set `h2` when the page header is nested under another `h1`, or
  pass `as="div"` when the surrounding page already provides a `header`
  landmark and this region should not add another one.

  ## Accessibility

  The root is the element chosen by `as`, a `header` by default. A `header`
  inside `main`, `section`, or `article` is not the page banner. The title is a
  real heading element, so it joins the document outline; choose `title_as` to
  keep that outline correct.

  Each slot is a plain region. Put a `breadcrumbs` landmark or a `tabs` widget
  inside the matching slot; the page header does not add roles or labels to its
  children.

  ## Theming

  The theme styles the parts through their `data-part` hooks. Reach for a
  component variable first, such as `--fl-page-header-padding-inline`; when the
  theme does not expose a value, target the part in the app stylesheet. The
  title's type scale is the usual case, because it belongs to the app:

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
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "id",
          value: "string",
          description: "Unique component DOM id. Generated when omitted."
        },
        %Meta.PartAttr{
          name: "[data-element]",
          value: "page_header",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the page header root."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "An optional accessible name for the header landmark."
        }
      ],
      breadcrumbs: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "breadcrumbs",
          description: "The region above the title that holds the breadcrumb trail."
        }
      ],
      row: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "row",
          description: "The title row that holds the heading and actions."
        }
      ],
      leading: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "leading",
          description:
            "An optional control before the heading, such as a mobile menu or back button."
        }
      ],
      heading: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "heading",
          description: "The heading column: title, description, and metadata."
        }
      ],
      title: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "title",
          description: "The title element, whose tag comes from `title_as`."
        }
      ],
      description: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "description",
          description: "The supporting description below the title."
        }
      ],
      meta: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "meta",
          description: "The metadata region below the description, such as badges or status."
        }
      ],
      actions: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "actions",
          description: "The action region at the inline end of the title row."
        }
      ],
      tabs: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "tabs",
          description: "The full-width region below the title row, normally a tabs component."
        }
      ]
    ]
  end

  @impl true
  def build_attrs(assigns) do
    id = assigns.id || FlintUI.API.use_id("fl-page-header")

    %{
      root: %{
        "id" => id,
        "data-element" => "page_header",
        "data-part" => "root",
        "aria-label" => assigns.aria_label
      },
      breadcrumbs: %{"data-part" => "breadcrumbs"},
      row: %{"data-part" => "row"},
      leading: %{"data-part" => "leading"},
      heading: %{"data-part" => "heading"},
      title: %{"data-part" => "title"},
      description: %{"data-part" => "description"},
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

  attr :flint_parts, :map, default: nil, doc: false

  attr :as, :string,
    default: "header",
    doc:
      "The root element. A local page header is a `header`; use `div` when the surrounding page already has a banner and this region should not add a header element."

  attr :id, :string, default: nil, doc: "Unique component DOM id. Generated when omitted."

  attr :title, :string, required: true, doc: "The page title."

  attr :title_as, :string,
    values: ~w(h1 h2 h3 h4 h5 h6),
    default: "h1",
    doc:
      "The heading element for the title. Keep `h1` for a page; use `h2` when the header is nested under another `h1`."

  attr :description, :string,
    default: nil,
    doc: "Supporting text rendered under the title."

  attr :aria_label, :string,
    default: nil,
    doc:
      "An optional accessible name for the header landmark. Leave it empty when the page provides its own name."

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :breadcrumbs, doc: "The region above the title, normally a breadcrumbs component." do
    attr :class, :any, doc: "Additional classes for the breadcrumbs region."
  end

  slot :leading, doc: "An optional control before the heading in the title row." do
    attr :class, :any, doc: "Additional classes for the leading region."
  end

  slot :actions, doc: "Actions at the inline end of the title row." do
    attr :class, :any, doc: "Additional classes for the actions region."
  end

  slot :meta, doc: "Metadata under the description, such as badges or a status." do
    attr :class, :any, doc: "Additional classes for the metadata region."
  end

  slot :tabs, doc: "A full-width region below the title row, normally a tabs component." do
    attr :class, :any, doc: "Additional classes for the tabs region."
  end

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      <div :if={@breadcrumbs != []} {@flint_parts[:breadcrumbs]} class={slot_class(@breadcrumbs)}>
        {render_slot(@breadcrumbs)}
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
