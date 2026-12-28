defmodule FlintUI.Base.Icon do
  @moduledoc """
  Renders a decorative or labeled icon.

  The `name` is applied verbatim as a CSS class. FlintUI does not ship icon
  assets; the host application provides the classes, for example a Tailwind
  plugin that exposes `lucide-*` utilities (the docs site does exactly this).
  Tailwind and other source-scanning pipelines only emit classes that appear
  literally in the scanned files, so safelist any names you build at runtime.

  FlintUI's own components default to the semantic `fl-icon-*` aliases
  (`fl-icon-close`, `fl-icon-warning`, and so on). Those follow the installed
  icon set and switch with `data-icon-set` on an ancestor. Every app-level
  catalog key has an alias too. Pass a set class directly to opt out. Size and
  color are controlled through `class`:

      <.icon name="lucide-house" />
      <.icon name="lucide-x" class="size-5" />
      <.icon name="lucide-circle-alert" label="Error" class="size-5 text-red-500" />

  For an app-level icon that follows `data-icon-set`, use its generated alias.
  That switch is pure CSS and needs no server render:

      <.icon name={FlintUI.Icons.icon_name(:card)} />

  ## Styling

  The base is unstyled. The generated styled component adds `size` and an
  optional tile through `variant`, `shape`, and `color`:

      <.icon name="lucide-bell" variant="soft" shape="circle" color="primary" />

  `variant="ghost"` is the default plain icon. `soft`, `subtle`, `solid`, and
  `outline` wrap the glyph in a shaped tile; `shape` selects `square`, `rounded`,
  or `circle`, and `color` follows the shared color roles and palette hues.
  `subtle` mirrors the badge's subtle variant: a tinted fill with a matching
  border and the role-colored glyph. The tile padding and colors are exposed as
  CSS variables. `class` targets the glyph, so motion classes animate the icon
  without rotating its tile.

  ## Accessibility

  Icons are decorative by default and hidden from assistive technology. When an
  icon conveys meaning on its own, pass `label` to expose it as an image with an
  accessible name:

      <.icon name="lucide-circle-alert" label="Error" />
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "icon", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
        %{
          name: "aria-hidden",
          value: "true",
          doc: "Present when the icon is decorative, the default without a `label`."
        },
        %{
          name: "role",
          value: "img",
          doc: "Present when `label` exposes the icon as an image."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name from `label`."
        }
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :icon,
      type: :element,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "icon",
        "data-part" => "root"
      }
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :name,
        type: :string,
        required: true,
        doc:
          "The icon CSS class (e.g. `\"lucide-house\"` or `\"fl-icon-close\"`), applied verbatim as a class."
      },
      %{
        name: :class,
        type: :any,
        default: nil,
        doc: "Additional classes for sizing. The base component ships no size of its own."
      },
      %{
        name: :label,
        type: :string,
        default: nil,
        doc: "An accessible name. When set, the icon is exposed as a labeled image."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <span
      {@rest}
      class={[@name, @class]}
      aria-hidden={is_nil(@label) && "true"}
      role={@label && "img"}
      aria-label={@label}
      {@flint_parts[:root]}
    />
    """
  end
end
