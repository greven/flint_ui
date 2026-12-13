defmodule FlintUI.Base.Item do
  @moduledoc """
  A content row with media, a title, supporting text, actions, and an optional
  footer.

  Use an item for a row of content rather than for a menu. It is the row behind
  settings lists, search results, file lists, notifications, and member lists.
  For a form control, use the field components instead; an item only displays
  content.

  ## Examples

      <FlintUI.item_group>
        <FlintUI.item>
          <:media><FlintUI.avatar src={@user.avatar_url} /></:media>
          <:title>José Valim</:title>
          <:description>valim@elixir.com</:description>
          <:actions><FlintUI.button size="sm">Edit profile</FlintUI.button></:actions>
        </FlintUI.item>
      </FlintUI.item_group>

  The default slot renders after the description as additional content. Use the
  `:footer` slot for a full-width row below the main line, such as metadata or a
  second action row.

  Pass `href`, `navigate`, or `patch` to render the whole item as a link:

      <FlintUI.item navigate={~p"/settings/profile"}>
        <:title>Profile</:title>
        <:description>Name, email, and avatar.</:description>
      </FlintUI.item>

  A linked item is a single anchor, so do not put buttons or links inside it.
  Keep the item non-linked when it contains actions, or move those actions
  outside the item.

  ## Accessibility

  The item is a plain container with no implicit role. Choose the root element
  with `as` (for example `"li"` inside an `item_group` rendered as `"ul"`) when
  list semantics are appropriate. A linked item renders a native `<a>` and keeps
  link semantics; its content is its accessible name, so make the title
  meaningful on its own.

  Media is decorative unless it conveys information. Give an image meaningful
  alt text when it does, and keep avatars and icons decorative when the title
  already names the row.

  ## Keyboard

  A linked item behaves like any link: `Tab` moves focus to it and `Enter`
  follows it. A non-linked item adds no tab stop and no keyboard behavior.
  """

  use FlintUI.Component

  @impl true
  def meta do
    %Meta{
      name: :item,
      type: :data,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def parts_attrs do
    [
      root: [
        %Meta.PartAttr{
          name: "[data-element]",
          value: "item",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the item root element."
        },
        %Meta.PartAttr{
          name: "[data-link]",
          value: "boolean",
          description: "Present when `href`, `navigate`, or `patch` renders the root as a link."
        }
      ],
      media: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "media",
          description: "Identifies the leading media region, rendered from the `:media` slot."
        }
      ],
      content: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "content",
          description:
            "Identifies the content column wrapping the title, description, and default slot."
        }
      ],
      title: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "title",
          description: "Identifies the title, rendered from the `:title` slot."
        }
      ],
      description: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "description",
          description: "Identifies the supporting text, rendered from the `:description` slot."
        }
      ],
      body: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "body",
          description: "Identifies additional content rendered from the default slot."
        }
      ],
      actions: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "actions",
          description:
            "Identifies the trailing actions region, rendered from the `:actions` slot."
        }
      ],
      footer: [
        %Meta.PartAttr{
          name: "[data-part]",
          value: "footer",
          description:
            "Identifies the full-width footer region, rendered from the `:footer` slot."
        }
      ]
    ]
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description: "Moves focus to a linked item. A non-linked item is not focusable."
      },
      %Meta.Keyboard{
        keys: "Enter",
        description: "Follows a linked item. A non-linked item adds no keyboard behavior."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root: %{
        "data-element" => "item",
        "data-part" => "root",
        "data-link" => link?(assigns)
      },
      media: %{"data-part" => "media"},
      content: %{"data-part" => "content"},
      title: %{"data-part" => "title"},
      description: %{"data-part" => "description"},
      body: %{"data-part" => "body"},
      actions: %{"data-part" => "actions"},
      footer: %{"data-part" => "footer"}
    }
  end

  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  attr :as, :string,
    default: "div",
    doc:
      "The HTML element to render the item root as. Ignored when `href`, `navigate`, or `patch` renders a link."

  attr :rest, :global,
    include: ~w(href navigate patch replace method csrf_token target rel download
                hreflang referrerpolicy),
    doc:
      "Additional HTML attributes. Pass `href`, `navigate`, or `patch` to render the item root as a link."

  slot :media, doc: "Leading media, such as an avatar, icon, or image."

  slot :title, doc: "The item title."

  slot :description, doc: "Supporting text rendered under the title."

  slot :inner_block, doc: "Additional content rendered after the description."

  slot :actions, doc: "Trailing actions, such as a button or a chevron."

  slot :footer, doc: "Full-width content rendered below the main row, such as metadata."

  @impl true
  def render(assigns) do
    if link?(assigns) do
      ~H"""
      <.link {@rest} {@flint_parts[:root]}>
        {item_content(assigns)}
      </.link>
      """
    else
      ~H"""
      <.dynamic_tag tag_name={@as} {@rest} {@flint_parts[:root]}>
        {item_content(assigns)}
      </.dynamic_tag>
      """
    end
  end

  defp item_content(assigns) do
    ~H"""
    <% media = render_slot(@media) %>
    <% title = render_slot(@title) %>
    <% description = render_slot(@description) %>
    <% body = render_slot(@inner_block) %>
    <% actions = render_slot(@actions) %>
    <% footer = render_slot(@footer) %>
    <% content? = present?(title) or present?(description) or present?(body) %>
    <div :if={present?(media)} {@flint_parts[:media]}>{media}</div>
    <div :if={content?} {@flint_parts[:content]}>
      <div :if={present?(title)} {@flint_parts[:title]}>{title}</div>
      <div :if={present?(description)} {@flint_parts[:description]}>{description}</div>
      <div :if={present?(body)} {@flint_parts[:body]}>{body}</div>
    </div>
    <div :if={present?(actions)} {@flint_parts[:actions]}>{actions}</div>
    <div :if={present?(footer)} {@flint_parts[:footer]}>{footer}</div>
    """
  end

  defp link?(assigns) do
    rest = Map.get(assigns, :rest, %{})

    Enum.any?([:href, :navigate, :patch], &present_attr?(rest[&1]))
  end

  defp present_attr?(value), do: value not in [nil, false, ""]

  defp present?(nil), do: false

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end
end
