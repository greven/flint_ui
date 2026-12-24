defmodule FlintUI.Base.Empty do
  @moduledoc """
  A centered placeholder for a region that has no content yet.

  An empty state explains what is missing and gives the user a next step. Use it
  when a list, table, search, or page has loaded successfully but has nothing to
  show. For a region that is still loading, use `FlintUI.Base.skeleton` or
  `FlintUI.Base.loading` instead.

      <.empty
        icon="lucide-folder-plus"
        title="No Projects Yet"
        description="You haven't created any projects yet. Get started by creating your first project."
      >
        <:actions>
          <.button>Create Project</.button>
          <.button variant="surface">Import Project</.button>
        </:actions>
        <:footer>
          <.link navigate="/guides/projects">Learn More</.link>
        </:footer>
      </.empty>

  The `title` names the state, and the `description` explains it. Both are plain
  text; render any additional content in the default slot, which appears between
  the description and the actions. `:actions` holds the primary controls, and
  `:footer` holds a secondary line such as a link.

  ## Media

  Set `icon` to render an icon in the styled media tile. For an avatar, image,
  or illustration, use the `:media` slot instead; the slot wins over `icon` and
  is rendered without the icon tile. The generated icon is decorative and hidden
  from assistive technology. A custom media slot keeps its own semantics, so
  give an image meaningful alt text when the image carries information.

  ## Accessibility

  The title renders as an `h2` by default. Set `title_as` to the heading level
  that fits the surrounding page, for example `"h3"` inside a card or section,
  or `"p"` when the state is purely visual. When `title_id` is set, the root
  points at it with `aria-labelledby`; `description_id` does the same for
  `aria-describedby`. Pass an explicit `aria-label` to name the root yourself.

  An empty state is static, so it adds no live-region behavior. When content
  changes from loading to empty, announce the transition from a polite status
  region or use `FlintUI.Base.toaster`; do not rely on the empty state appearing to
  announce itself.

  The actions and footer keep their native control semantics. The component
  adds no keyboard interaction of its own.

  ## Styling

  The base is unstyled. The generated styled component adds the centered layout
  and maps `variant` and `size` onto `data-*` hooks:

    * `variant="ghost"` (the default) is the bare, centered composition.
    * `variant="outline"` frames it as a standalone panel.
    * `variant="soft"` frames it with a subtle fill and edge.

  Sizes are `sm`, `md`, and `lg`, controlling the media tile and type scale.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "empty", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the empty-state root element."},
        %{
          name: "aria-labelledby",
          value: "string",
          doc:
            "Set from `title_id` when a title is present and no explicit `aria-label` is supplied."
        },
        %{
          name: "aria-describedby",
          value: "string",
          doc: "Set from `description_id` when a description is present."
        }
      ],
      header: [
        %{
          name: "[data-part]",
          value: "header",
          doc: "Identifies the region wrapping the media, title, and description."
        }
      ],
      media: [
        %{name: "[data-part]", value: "media", doc: "Identifies the media region."},
        %{
          name: "[data-media]",
          value: "\"icon\" | \"custom\"",
          doc:
            "`icon` for the generated icon tile, `custom` when the `:media` slot supplies the content."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc:
            "Present on the generated icon media. A custom `:media` slot keeps its own semantics."
        }
      ],
      title: [
        %{name: "[data-part]", value: "title", doc: "Identifies the title element."},
        %{name: "id", value: "string", doc: "The title id, from `title_id`."}
      ],
      description: [
        %{name: "[data-part]", value: "description", doc: "Identifies the description element."},
        %{name: "id", value: "string", doc: "The description id, from `description_id`."}
      ],
      body: [
        %{
          name: "[data-part]",
          value: "body",
          doc: "Identifies the default-slot body rendered before the actions."
        }
      ],
      actions: [
        %{name: "[data-part]", value: "actions", doc: "Identifies the primary action row."}
      ],
      footer: [
        %{name: "[data-part]", value: "footer", doc: "Identifies the secondary footer row."}
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :empty,
      type: :feedback,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    rest = Map.get(assigns, :rest, %{})

    %{
      root: %{
        "data-element" => "empty",
        "data-part" => "root",
        "aria-labelledby" => labelled_by(assigns, rest),
        "aria-describedby" => described_by(assigns)
      },
      header: %{"data-part" => "header"},
      media: %{"data-part" => "media"},
      title: %{"data-part" => "title", "id" => assigns.title_id},
      description: %{"data-part" => "description", "id" => assigns.description_id},
      body: %{"data-part" => "body"},
      actions: %{"data-part" => "actions"},
      footer: %{"data-part" => "footer"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :as,
        type: :string,
        default: "div",
        doc: "The HTML element to render the empty-state root as."
      },
      %{
        name: :icon,
        type: :string,
        default: nil,
        doc:
          "An icon class rendered in the styled media tile, such as `\"lucide-folder-plus\"`. The `:media` slot takes precedence."
      },
      %{
        name: :title,
        type: :string,
        default: nil,
        doc: "The title text. It renders as `title_as`, an `h2` by default."
      },
      %{
        name: :description,
        type: :string,
        default: nil,
        doc: "Supporting text rendered below the title."
      },
      %{
        name: :title_as,
        type: :string,
        default: "h2",
        doc: "The HTML element for the title, for example `\"h2\"`, `\"h3\"`, or `\"p\"`.
          Choose the level that fits the surrounding page."
      },
      %{
        name: :title_id,
        type: :string,
        default: nil,
        doc: "The DOM id for the title element. When set, the root uses it for `aria-labelledby`
          unless `aria-label` is provided."
      },
      %{
        name: :description_id,
        type: :string,
        default: nil,
        doc:
          "The DOM id for the description element. When set, the root uses it for `aria-describedby`."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :media,
        doc:
          "Custom media such as an avatar, image, or illustration. Takes precedence over `icon`,
          the slot is not marked decorative."
      },
      %{name: :actions, doc: "Primary controls rendered below the body, such as buttons."},
      %{name: :footer, doc: "Secondary content rendered below the actions, such as a link."},
      %{
        name: :inner_block,
        doc: "Additional body content rendered between the description and the actions."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <% media = render_slot(@media) %>
    <% body = render_slot(@inner_block) %>
    <% actions = render_slot(@actions) %>
    <% footer = render_slot(@footer) %>
    <% custom_media? = present?(media) %>
    <% title? = text?(@title) %>
    <% description? = text?(@description) %>
    <% media? = custom_media? or text?(@icon) %>
    <% header? = media? or title? or description? %>
    <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
      <div :if={header?} {@flint_parts[:header]}>
        <div
          :if={media?}
          {@flint_parts[:media]}
          data-media={if custom_media?, do: "custom", else: "icon"}
          aria-hidden={if custom_media?, do: nil, else: "true"}
        >
          <%= if custom_media? do %>
            {media}
          <% else %>
            <FlintUI.Base.icon name={@icon} />
          <% end %>
        </div>
        <.dynamic_tag :if={title?} tag_name={@title_as} {@flint_parts[:title]}>
          {@title}
        </.dynamic_tag>
        <p :if={description?} {@flint_parts[:description]}>{@description}</p>
      </div>
      <div :if={present?(body)} {@flint_parts[:body]}>{body}</div>
      <div :if={present?(actions)} {@flint_parts[:actions]}>{actions}</div>
      <div :if={present?(footer)} {@flint_parts[:footer]}>{footer}</div>
    </.dynamic_tag>
    """
  end

  defp labelled_by(assigns, rest) do
    if text?(assigns.title) and is_binary(assigns.title_id) and not aria_named?(rest) do
      assigns.title_id
    end
  end

  defp described_by(assigns) do
    if text?(assigns.description) and is_binary(assigns.description_id) do
      assigns.description_id
    end
  end

  defp aria_named?(rest) when is_map(rest) do
    Enum.any?([:aria_label, :"aria-label", "aria_label", "aria-label"], &Map.has_key?(rest, &1))
  end

  defp aria_named?(_rest), do: false

  defp text?(value) when is_binary(value), do: String.trim(value) != ""
  defp text?(_value), do: false

  defp present?(nil), do: false

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end
end
