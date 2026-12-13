defmodule FlintUI.Base.Skeleton do
  @moduledoc """
  Shows a placeholder shape while its content loads.

  A skeleton is a decorative box, so it has no content of its own. The base
  component supplies the semantics and the `data-element` hooks; the styled
  theme supplies the default fill, line height, radius, and motion. Set the
  size, shape, and layout with `class` or `style`, which keeps the placeholder in
  step with the content it stands in for:

      <.skeleton class="fl-size-xl fl-rounded-full" />

      <.skeleton class="fl-w-3/4" style="block-size: 0.75rem" />

      <.skeleton as="span" class="fl-inline-block fl-w-1/2" />

  ## Sizing and shape

  The styled skeleton renders as a block line at 100% inline size and one rem
  tall. Use `class` for the shared utilities and `style` when a value has no
  utility, such as an exact line height. Widths, radii, and circles are ordinary
  layout decisions, so they compose with the rest of the layout instead of
  adding fixed size props that cannot respond to a breakpoint.

  The base component ships no size of its own. When you use it without the
  styled theme, give it a size and a background in your own stylesheet.

  ## Accessibility

  The skeleton is `aria-hidden="true"`: it is decorative, and it has no text for
  assistive technology to announce. Put the loading state on the region that
  owns the placeholder:

      <div aria-busy="true" aria-label="Loading profile">
        <.skeleton class="fl-size-xl fl-rounded-full" />
      </div>

  Keep that region's accessible name accurate while it loads. When the content
  arrives, replace the skeleton and clear `aria-busy`. Do not wrap content in a
  skeleton to indicate loading; render the content only when it is ready.
  """

  use FlintUI.Component

  @impl true
  def meta do
    %Meta{
      name: :skeleton,
      type: :feedback,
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
          value: "skeleton",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the placeholder box."
        },
        %Meta.PartAttr{
          name: "aria-hidden",
          value: "true",
          description:
            "The placeholder is decorative. Put `aria-busy` and an accessible name on the region that is loading."
        }
      ]
    ]
  end

  @impl true
  def build_attrs(_assigns) do
    %{
      root: %{
        "data-element" => "skeleton",
        "data-part" => "root",
        "aria-hidden" => "true"
      }
    }
  end

  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  attr :as, :string,
    default: "div",
    doc:
      "The HTML element to render the placeholder as. Use an inline element such as `span` when the skeleton sits inside text."

  attr :class, :any,
    default: nil,
    doc: "Additional classes for size, shape, and layout. The base ships no size of its own."

  attr :rest, :global, doc: "Additional HTML attributes."

  @impl true
  def render(assigns) do
    ~H"""
    <.dynamic_tag tag_name={@as} {@rest} class={@class} {@flint_parts[:root]}></.dynamic_tag>
    """
  end
end
