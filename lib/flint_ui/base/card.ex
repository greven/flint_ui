defmodule FlintUI.Base.Card do
  @moduledoc """
  A container that groups related content into an optional header, sections and
  an optional footer.

  ## Examples

      <FlintUI.Base.card>
        <:title>Starred repositories</:title>
        <:description>Updated 2 minutes ago</:description>
        <:header_actions>
          <FlintUI.Base.button>Edit</FlintUI.Base.button>
        </:header_actions>
        <ul>
          <li>flint_ui</li>
        </ul>
        <:section>
          <p>More detail</p>
        </:section>
        <:footer>3 repositories</:footer>
        <:footer_actions>
          <FlintUI.Base.button variant="surface">View logs</FlintUI.Base.button>
        </:footer_actions>
      </FlintUI.Base.card>

  Pass `href`, `navigate`, or `patch` to render the root as a link:

      <FlintUI.Base.card href={~p"/repositories/flint_ui"} title_id="repo-title">
        <:title>flint_ui</:title>
        <:description>Updated 2 minutes ago</:description>
        <p>Open the repository</p>
      </FlintUI.Base.card>

  A linked card is a single anchor, so do not put buttons or links inside it.
  Use a regular card with a separate link or action when the card needs nested
  controls.

  The default slot is shorthand for the first body section. Additional sections
  use the repeatable `:section` slot. The card's `padded` setting is the default
  for every body section; each `:section` can override it with `padded` to mix
  padded and full-bleed content. The default slot inherits the card setting.

  A `:section` can also override the styled card's `body="divided"` treatment
  with `divided`: `true` draws a divider before the section, `false` suppresses
  it, and omitting the attribute inherits the card treatment.

  The title renders before the description by default. Set
  `title_position="end"` to render it after the description, for example when
  the description is a label above the title. The title moves in DOM order, so
  reading order matches the visual order.

  The card is structural: it renders a root element with `data-part` hooks for
  each region (`root`, `corner`, `header`, `title`, `description`,
  `header-actions`, `header-content`, `body`, `section`, `footer`,
  `footer-content`, `footer-actions`). The default slot and the repeatable
  `:section` slots live inside the body region; the header and footer sit
  outside it. The generated styled component adds the surface treatment and
  body treatments.

  The `:corner` slot renders decorative corner content as the first child of the
  root, such as an external-link arrow. The styled theme positions it in the
  top-right corner and dims it; the base leaves placement and styling to the
  caller.

      <.card href="https://example.com" title_id="docs-title">
        <:corner><.icon name="lucide-arrow-up-right" /></:corner>
        <:title>Documentation</:title>
      </.card>

  Header and footer actions use separate slots because Phoenix slot entries must
  be direct children of the component; slots cannot be nested. Each actions slot
  can be repeated or contain multiple controls.

  ## Accessibility

  The card is a plain container with no implicit role. Choose the root element
  with `as` (for example `"section"`, `"article"` or `"li"`) when a landmark or
  list semantics are appropriate, and give it an accessible name with
  `aria-labelledby` pointing at `title_id`.

  Set `title_as` to render the title as a heading (for example `"h2"` or
  `"h3"`) when the card introduces a section of the page. Pair it with
  `aria-labelledby` and `title_id` so the card and the heading share one name,
  and use `description_id` to expose the supporting text as a description.

  A linked card renders a native `<a>` and uses `title_id` for
  `aria-labelledby`, so set a title when the card is a link. A link card is one
  anchor: nested buttons and links are invalid. Keep the card non-linked when it
  contains actions, or move those actions outside the card.

  The `:corner` slot is decorative. Do not rely on a corner arrow to announce
  that a link leaves the site: say so in the title or supporting text, and set
  `target` and `rel` yourself when it opens a new tab.

  `orientation` is a layout hook for the styled theme. It does not add
  `aria-orientation`; set that yourself only if you give the card a role that
  expects it.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "card", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the card root element."},
        %{
          name: "[data-orientation]",
          value: "\"vertical\" | \"horizontal\"",
          doc: "The layout direction, for styling."
        },
        %{
          name: "[data-link]",
          value: "boolean",
          doc: "Present when `href`, `navigate`, or `patch` renders the root as a link."
        },
        %{
          name: "[data-title-position]",
          value: "\"start\" | \"end\"",
          doc: "The title position, from the `title_position` attribute."
        },
        %{
          name: "aria-labelledby",
          value: "string",
          doc: "Names the linked card from `title_id`, unless the caller set an `aria-label`."
        }
      ],
      corner: [
        %{
          name: "[data-part]",
          value: "corner",
          doc: "Identifies the decorative corner content rendered from the `:corner` slot."
        }
      ],
      header: [
        %{
          name: "[data-part]",
          value: "header",
          doc: "Identifies the header region wrapping the title, description and actions."
        }
      ],
      title: [
        %{name: "[data-part]", value: "title", doc: "Identifies the title element."},
        %{
          name: "id",
          value: "string",
          doc: "The title id, from `title_id`. A linked card also uses it for `aria-labelledby`."
        }
      ],
      description: [
        %{name: "[data-part]", value: "description", doc: "Identifies the description element."},
        %{name: "id", value: "string", doc: "The description id, from `description_id`."}
      ],
      header_actions: [
        %{
          name: "[data-part]",
          value: "header-actions",
          doc: "Identifies the header actions element."
        }
      ],
      header_content: [
        %{
          name: "[data-part]",
          value: "header-content",
          doc:
            "Identifies additional header content rendered after the title, description and actions."
        }
      ],
      body: [
        %{
          name: "[data-part]",
          value: "body",
          doc: "Identifies the body region wrapping the default slot and any additional sections."
        }
      ],
      section: [
        %{
          name: "[data-part]",
          value: "section",
          doc: "Identifies a content section, including the implicit first section."
        },
        %{
          name: "[data-padded]",
          value: "boolean",
          doc:
            "Present when the section carries the card inset, from the `:section` `padded` override
            or the root `padded` attribute."
        },
        %{
          name: "[data-divided]",
          value: "\"true\" | \"false\"",
          doc:
            "Present when a `:section` overrides the card's divider treatment. `true` draws a divider before the
            section, `false` suppresses it."
        }
      ],
      footer: [
        %{name: "[data-part]", value: "footer", doc: "Identifies the footer region."}
      ],
      footer_content: [
        %{
          name: "[data-part]",
          value: "footer-content",
          doc: "Identifies the content at the start of the footer."
        }
      ],
      footer_actions: [
        %{
          name: "[data-part]",
          value: "footer-actions",
          doc: "Identifies the actions at the end of the footer."
        }
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :card,
      type: :data,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    link? = !!link?(assigns)
    rest = Map.get(assigns, :rest, %{})

    %{
      root: %{
        "data-element" => "card",
        "data-part" => "root",
        "data-orientation" => assigns.orientation,
        "data-title-position" => assigns.title_position,
        "data-link" => link?,
        "aria-labelledby" => link? && assigns.title_id && !aria_label?(rest) && assigns.title_id
      },
      corner: %{"data-part" => "corner"},
      header: %{"data-part" => "header"},
      title: %{"data-part" => "title", "id" => assigns.title_id},
      description: %{"data-part" => "description", "id" => assigns.description_id},
      header_actions: %{"data-part" => "header-actions"},
      header_content: %{"data-part" => "header-content"},
      body: %{"data-part" => "body"},
      footer: %{"data-part" => "footer"},
      footer_content: %{"data-part" => "footer-content"},
      footer_actions: %{"data-part" => "footer-actions"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :as,
        type: :string,
        default: "div",
        doc:
          "The HTML element to render the card root as. Ignored when `href`, `navigate`, or `patch` renders a link."
      },
      %{
        name: :title_id,
        type: :string,
        default: nil,
        doc: "The DOM id for the title element. A linked card also uses it for `aria-labelledby`."
      },
      %{
        name: :title_as,
        type: :string,
        default: "div",
        doc:
          "The HTML element for the title, for example `\"h2\"` or `\"h3\"` when the card should carry heading
          semantics. Set `aria-labelledby` to `title_id` on the root."
      },
      %{
        name: :description_id,
        type: :string,
        default: nil,
        doc: "The DOM id for the description element. Point `aria-describedby` at it to
          describe the card by its supporting text."
      },
      %{
        name: :orientation,
        type: :string,
        default: "vertical",
        values: ~w(vertical horizontal),
        doc: "The layout direction of the card's direct regions."
      },
      %{
        name: :title_position,
        type: :string,
        default: "start",
        values: ~w(start end),
        doc:
          "Where the title sits relative to the description. `start` renders it before the description,
          `end` renders it after it."
      },
      %{
        name: :padded,
        type: :boolean,
        default: true,
        doc:
          "Adds the card inset to every body section by default. Set false for full-bleed content,
          or override individual `:section` entries."
      },
      %{
        name: :rest,
        type: :global,
        include: ~w(href navigate patch replace method csrf_token target rel download
                hreflang referrerpolicy),
        doc:
          "Additional HTML attributes. Pass `href`, `navigate`, or `patch` to render the card root as a link."
      }
    ],
    slots: [
      %{name: :title, doc: "The card title. Rendered in the header."},
      %{
        name: :description,
        doc:
          "Supporting text rendered under the title, or above it when `title_position=\"end\"`."
      },
      %{
        name: :corner,
        doc:
          "Decorative corner content, such as an external-link arrow. Rendered as the first child of the root,
          the styled theme positions it in the top-right corner."
      },
      %{
        name: :header_actions,
        doc: "Actions rendered at the end of the header, such as buttons. May be repeated."
      },
      %{
        name: :header,
        doc: "Additional content rendered full-width below the title, description and actions."
      },
      %{
        name: :inner_block,
        doc: "Shorthand for the first body section. Additional sections use `:section`."
      },
      %{
        name: :section,
        doc: "An additional body section rendered after the implicit first section.",
        attrs: [
          %{
            name: :padded,
            type: :boolean,
            doc:
              "Overrides the card's `padded` setting for this section. Set false for full-bleed content; omit to inherit."
          },
          %{
            name: :divided,
            type: :boolean,
            doc:
              "Overrides the card's divider treatment for this section. Set true to draw a divider before it,
              false to suppress it, and omit to inherit."
          }
        ]
      },
      %{name: :footer, doc: "Content rendered at the start of the footer."},
      %{
        name: :footer_actions,
        doc:
          "Actions rendered at the end of the footer, such as buttons. May be repeated. The styled card's `footer_layout`
          prop can spread them across the footer or stack them on their own full-width lines, primary first."
      }
    ]
  )

  @impl true
  def render(assigns) do
    if link?(assigns) do
      ~H"""
      <.link {@rest} {@flint_parts[:root]}>
        {card_content(assigns)}
      </.link>
      """
    else
      ~H"""
      <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
        {card_content(assigns)}
      </.dynamic_tag>
      """
    end
  end

  defp card_content(assigns) do
    ~H"""
    <% title = render_slot(@title) %>
    <% description = render_slot(@description) %>
    <% corner = render_slot(@corner) %>
    <% header_actions = render_slot(@header_actions) %>
    <% header_content = render_slot(@header) %>
    <% body_content = render_slot(@inner_block) %>
    <% footer_content = render_slot(@footer) %>
    <% footer_actions = render_slot(@footer_actions) %>
    <% title? = present?(title) %>
    <% description? = present?(description) %>
    <% corner? = present?(corner) %>
    <% header_actions? = present?(header_actions) %>
    <% header_content? = present?(header_content) %>
    <% body? = present?(body_content) or @section != [] %>
    <% footer_content? = present?(footer_content) %>
    <% footer_actions? = present?(footer_actions) %>
    <% footer? = footer_content? || footer_actions? %>
    <div :if={corner?} {@flint_parts[:corner]}>{corner}</div>
    <div
      :if={title? || description? || header_actions? || header_content?}
      {@flint_parts[:header]}
    >
      <.dynamic_tag
        :if={title? and @title_position == "start"}
        tag_name={@title_as}
        {@flint_parts[:title]}
      >
        {title}
      </.dynamic_tag>
      <div :if={description?} {@flint_parts[:description]}>{description}</div>
      <.dynamic_tag
        :if={title? and @title_position == "end"}
        tag_name={@title_as}
        {@flint_parts[:title]}
      >
        {title}
      </.dynamic_tag>
      <div :if={header_actions?} {@flint_parts[:header_actions]}>{header_actions}</div>
      <div :if={header_content?} {@flint_parts[:header_content]}>{header_content}</div>
    </div>
    <div :if={body?} {@flint_parts[:body]}>
      <div
        :if={present?(body_content)}
        data-part="section"
        data-padded={@padded}
      >
        {body_content}
      </div>
      <div
        :for={section <- @section}
        data-part="section"
        data-padded={section_padded(section, @padded)}
        data-divided={section_divided(section)}
      >
        {render_slot(section)}
      </div>
    </div>
    <div :if={footer?} {@flint_parts[:footer]}>
      <div :if={footer_content?} {@flint_parts[:footer_content]}>{footer_content}</div>
      <div :if={footer_actions?} {@flint_parts[:footer_actions]}>{footer_actions}</div>
    </div>
    """
  end

  defp section_padded(section, default) do
    case section_option(section, :padded) do
      nil -> default
      value -> value
    end
  end

  defp section_divided(section) do
    case section_option(section, :divided) do
      nil -> nil
      value -> to_string(value)
    end
  end

  defp section_option(section, key) when is_map(section) do
    cond do
      Map.has_key?(section, key) -> Map.get(section, key)
      Map.has_key?(section, Atom.to_string(key)) -> Map.get(section, Atom.to_string(key))
      true -> nil
    end
  end

  defp section_option(_section, _key), do: nil

  defp link?(assigns) do
    rest = Map.get(assigns, :rest, %{})
    rest[:href] || rest[:navigate] || rest[:patch]
  end

  defp aria_label?(rest) when is_map(rest) do
    Map.has_key?(rest, :"aria-label") or Map.has_key?(rest, :aria_label) or
      Map.has_key?(rest, "aria-label") or Map.has_key?(rest, "aria_label")
  end

  defp aria_label?(_rest), do: false

  # A generated wrapper forwards every optional slot, so an unfilled one still
  # arrives as a one-entry list whose `render_slot/1` is a blank `%Rendered{}`
  # (truthy). Treat blank output as absent so the header/footer are skipped.
  defp present?(nil), do: false

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end
end
