defmodule FlintUI.Base.Breadcrumbs do
  @moduledoc """
  Shows where the current page sits in the site hierarchy as a trail of links.

  The root is a `nav` landmark labelled with `label`, and the trail is an
  ordered list:

      <FlintUI.Base.breadcrumbs label="Breadcrumb">
        <FlintUI.Base.breadcrumbs_item navigate="/">Home</FlintUI.Base.breadcrumbs_item>
        <FlintUI.Base.breadcrumbs_item navigate="/blog">Blog</FlintUI.Base.breadcrumbs_item>
        <FlintUI.Base.breadcrumbs_item current>Post</FlintUI.Base.breadcrumbs_item>
      </FlintUI.Base.breadcrumbs>

  Give every crumb that leads somewhere a destination with `href`, `navigate`,
  or `patch`, and mark the page being viewed with `current` on the last item.
  An item without a destination renders plain text, which is the right form for
  the current page and for a trail that ends on a section rather than a page.

  Breadcrumbs supplement the main navigation; they are not a replacement for
  it. Keep the trail short, start from a predictable root, and do not repeat
  the main navigation's labels verbatim unless that matches the hierarchy.

  ## Accessibility

  The root is a `nav` element, so assistive technology exposes it as a
  navigation landmark. Every breadcrumb trail needs an accessible name; `label`
  defaults to `"Breadcrumb"` and should be kept unless a page carries more than
  one trail.

  The current page carries `aria-current="page"` on its item content, whether
  that content is a link or plain text. Do not mark any other crumb as current.
  The ordered list keeps the trail's reading order, so a screen reader announces
  the position and the number of crumbs.

  The separators drawn by the styled layer are decorative and hidden from
  assistive technology. They must never carry information that the crumbs
  themselves do not.

  ## Keyboard

  The trail adds no keyboard behavior of its own. Each link is a native link:
  `Tab` moves through them and `Enter` follows the focused one. A plain-text
  crumb is not focusable.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "breadcrumbs", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the navigation landmark."},
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name of the navigation landmark."
        }
      ],
      list: [
        %{
          name: "[data-part]",
          value: "list",
          doc: "Identifies the ordered list that holds the crumbs."
        }
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :breadcrumbs,
      type: :navigation,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    %{
      root: %{
        "data-element" => "breadcrumbs",
        "data-part" => "root",
        "aria-label" => assigns.label
      },
      list: %{"data-part" => "list"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :label,
        type: :string,
        default: "Breadcrumb",
        doc: "The accessible name of the navigation landmark. Keep the default unless the
          page carries more than one breadcrumb trail."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, required: true, doc: "The breadcrumb items."}
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <nav {@rest} {@flint_parts[:root]}>
      <ol {@flint_parts[:list]}>
        {render_slot(@inner_block)}
      </ol>
    </nav>
    """
  end
end
