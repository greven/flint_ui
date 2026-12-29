defmodule FlintUI.Base.Image do
  @moduledoc """
  Renders an image with loading states, an optional blur placeholder, an
  error fallback, and optional `<picture>` sources.

  ## Examples

      <.image src="/photo.jpg" alt="A mountain lake" width={800} height={600} />

      <.image
        src="/photo.jpg"
        alt="A mountain lake"
        width={800}
        height={600}
        placeholder_src="/photo-blur.jpg"
      />

      <.image src="/photo.jpg" alt="A mountain lake" width={800} height={600}>
        <:source type="image/avif" srcset="/photo.avif" />
        <:source type="image/webp" srcset="/photo.webp" />
        <:fallback><span>Image unavailable</span></:fallback>
      </.image>

  The root carries `data-status="loading"` while the image loads. The bundled
  `flint.js` watches the image and updates the status to `loaded` or `error`,
  hiding the placeholder once the image paints and revealing the fallback on
  error. Without the bundle, the browser's native loading and broken-image UI
  applies and the fallback stays hidden.

  `width` and `height` are required so the browser reserves the image's space
  before it loads, preventing layout shift. Both take an integer or a digit
  string, like the HTML attributes. `class` applies to the root;
  `rest` applies to the `<img>`, so any image attribute such as `loading`,
  `decoding`, `fetchpriority`, `srcset`, or `sizes` is supported.

  Pass `placeholder_src` with a tiny image (a low-resolution variant or a data
  URI) to render a placeholder in the same box behind the image while it loads.
  The placeholder carries the same `width` and `height`, so the box stays
  reserved when the image fails. Pass `:source` slots to wrap the image in a
  `<picture>` with per-format `<source>` elements. Pass a `:fallback` slot to
  show custom content when the image fails to load.

  ## Accessibility

  The image gets `alt`; pass `alt=""` for a decorative image. The placeholder
  is decorative (`alt=""`, `aria-hidden`) and stays out of the accessibility
  tree. The fallback is hidden until an error occurs; label its content so it
  is announced when revealed.

  ## Keyboard

  The image is not interactive and adds no keyboard behavior.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "image", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
        %{
          name: "[data-status]",
          value: "\"loading\" | \"loaded\" | \"error\"",
          doc:
            "The image state. `loading` is server-rendered; the bundled script updates the others."
        }
      ],
      placeholder: [
        %{name: "[data-part]", value: "placeholder", doc: "Identifies the placeholder image."},
        %{name: "src", value: "string", doc: "The placeholder image URL from `placeholder_src`."},
        %{name: "alt", value: "\"\"", doc: "Empty: the placeholder is decorative."},
        %{
          name: "aria-hidden",
          value: "\"true\"",
          doc: "Keeps the placeholder out of the accessibility tree."
        },
        %{
          name: "width",
          value: "integer | string",
          doc: "The width from `width`, so the placeholder reserves the same box."
        },
        %{
          name: "height",
          value: "integer | string",
          doc: "The height from `height`, so the placeholder reserves the same box."
        },
        %{
          name: "hidden",
          value: "boolean",
          doc: "Set by the bundled script once the image loads."
        }
      ],
      image: [
        %{name: "[data-part]", value: "image", doc: "Identifies the image element."},
        %{name: "src", value: "string", doc: "The image URL."},
        %{name: "alt", value: "string", doc: "The image alternative text from `alt`."},
        %{
          name: "width",
          value: "integer | string",
          doc: "The image width in pixels from `width`."
        },
        %{
          name: "height",
          value: "integer | string",
          doc: "The image height in pixels from `height`."
        },
        %{
          name: "hidden",
          value: "boolean",
          doc: "Set by the bundled script when the image fails to load."
        }
      ],
      fallback: [
        %{name: "[data-part]", value: "fallback", doc: "Identifies the fallback element."},
        %{
          name: "hidden",
          value: "boolean",
          doc: "Present until the bundled script reveals the fallback on error."
        }
      ]
    ],
    states: [
      {"loading", attr: "[data-status]", value: "loading", doc: "The image is loading."},
      {"loaded", attr: "[data-status]", value: "loaded", doc: "The image has loaded."},
      {"error", attr: "[data-status]", value: "error", doc: "The image failed to load."}
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :image,
      type: :element,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "image",
        "data-part" => "root",
        "data-status" => "loading"
      },
      placeholder: %{"data-part" => "placeholder"},
      image: %{"data-part" => "image"},
      fallback: %{"data-part" => "fallback"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :src,
        type: :string,
        required: true,
        doc: "The image URL."
      },
      %{
        name: :alt,
        type: :string,
        required: true,
        doc: "The image alternative text. Pass `\"\"` for a decorative image."
      },
      %{
        name: :width,
        type: :any,
        required: true,
        doc:
          "The image width in pixels, as an integer or a digit string like the HTML attribute. Reserves space before the image loads."
      },
      %{
        name: :height,
        type: :any,
        required: true,
        doc:
          "The image height in pixels, as an integer or a digit string like the HTML attribute. Reserves space before the image loads."
      },
      %{
        name: :placeholder_src,
        type: :string,
        default: nil,
        doc: "A tiny placeholder image URL or data URI rendered behind the image while it loads."
      },
      %{
        name: :class,
        type: :any,
        default: nil,
        doc: "Additional classes for the root. `rest` applies to the `<img>` instead."
      },
      %{name: :root_attrs, type: :map, default: %{}, doc: false},
      %{
        name: :rest,
        type: :global,
        include: ~w(loading decoding fetchpriority crossorigin referrerpolicy sizes srcset),
        doc: "Additional HTML attributes, forwarded to the `<img>`."
      }
    ],
    slots: [
      %{
        name: :source,
        doc:
          "`<source>` elements for a `<picture>` wrapper around the image. Omit for a plain `<img>`.",
        attrs: [
          %{
            name: :type,
            type: :string,
            doc: "The source MIME type, such as `image/avif` or `image/webp`."
          },
          %{
            name: :srcset,
            type: :string,
            required: true,
            doc: "The source image URL or URL set."
          },
          %{name: :sizes, type: :string, doc: "The source `sizes` attribute."},
          %{name: :media, type: :string, doc: "The source `media` query."}
        ]
      },
      %{
        name: :fallback,
        doc:
          "Content shown when the image fails to load. Rendered hidden and revealed by the bundled script on error."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <span {@flint_parts[:root]} {@root_attrs} class={@class}>
      <img
        :if={@placeholder_src}
        {@flint_parts[:placeholder]}
        src={@placeholder_src}
        alt=""
        aria-hidden="true"
        width={@width}
        height={@height}
      />
      <%= if @source != [] do %>
        <picture>
          <%= for source <- @source do %>
            <source
              type={source[:type]}
              srcset={source[:srcset]}
              sizes={source[:sizes]}
              media={source[:media]}
            />
          <% end %>
          <img
            {@flint_parts[:image]}
            src={@src}
            alt={@alt}
            width={@width}
            height={@height}
            {@rest}
          />
        </picture>
      <% else %>
        <img {@flint_parts[:image]} src={@src} alt={@alt} width={@width} height={@height} {@rest} />
      <% end %>
      <span :if={@fallback != []} {@flint_parts[:fallback]} hidden>
        {render_slot(@fallback)}
      </span>
    </span>
    """
  end
end
