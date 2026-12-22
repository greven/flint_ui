defmodule FlintUI.Base.ColorSwatch do
  @moduledoc """
  A small square of color that previews a color value.

  Use it next to a label, inside a select option, or as a standalone indicator
  of a chosen color:

      <.color_swatch color="#1D72FE" />

      <.color_swatch color="var(--fl-color-pink-500)">Pink</.color_swatch>

  `color` accepts any CSS color value and is applied as an inline background.
  It also publishes the value as the `--fl-color-swatch-color` custom property,
  so the styled wrapper can derive a darker border shade from it. The
  `inner_block` renders content inside the swatch, centered by the styled
  wrapper.

  ## Copying

  Pass `copy` to render the swatch as a button that copies a value to the
  clipboard:

      <.color_swatch color="#1D72FE" copy />

      <.color_swatch color="var(--fl-color-pink-500)" copy value="#EC4899" />

  `value` sets what is copied and defaults to `color`. Copying is a client-side
  action delegated to the bundled `flint.js` through the shared `[data-copy]`
  behavior, so it needs the bundle and, for the Clipboard API, a secure context
  (HTTPS or `localhost`). The button briefly takes the `success` or `error`
  state and the result is announced through one shared, visually-hidden
  `role="status"` region. Without the bundle the button is inert; there is no
  server equivalent.

  ## Accessibility

  Without `copy` the swatch is a plain `span`: give it an `aria-label` (or keep
  it decorative with `aria-hidden`) when the color alone conveys meaning, since
  a color by itself is not announced.

  With `copy` the swatch is a native `<button>` with `type="button"`, so it
  never submits an enclosing form. Its accessible name comes from `label`,
  which defaults to `"Copy <value>"`; a caller-supplied `aria-label` overrides
  it. Keep the `inner_block` presentational (text or an icon): a button must
  not contain interactive content.

  ## Keyboard

  - `Tab` - moves focus to the button when `copy` is set.
  - `Enter` - copies the value.
  - `Space` - copies the value.
  """

  use FlintUI.Component

  alias FlintUI.Field

  @impl true
  def meta do
    %Meta{
      name: :color_swatch,
      type: :element,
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
          value: "color_swatch",
          description: "Identifies the component type."
        },
        %Meta.PartAttr{
          name: "[data-part]",
          value: "root",
          description: "Identifies the swatch root element."
        },
        %Meta.PartAttr{
          name: "style",
          value: "string",
          description:
            "Publishes `--fl-color-swatch-color` and the background from `color`, merged with any caller `style`."
        },
        %Meta.PartAttr{
          name: "[data-copy]",
          value: "boolean",
          description:
            "Marks the element as a copy trigger when `copy` is set. The bundled `flint.js` delegates the copy behavior to it."
        },
        %Meta.PartAttr{
          name: "[data-copy-value]",
          value: "string",
          description: "The literal text to copy: `value`, or `color` when `value` is not set."
        },
        %Meta.PartAttr{
          name: "[data-state]",
          value: ~s("success" | "error"),
          description:
            "Set by `flint.js` while copy feedback is visible, then removed. Absence is the idle state."
        },
        %Meta.PartAttr{
          name: "type",
          value: ~s("button"),
          description: "Present when `copy` is set, so the control never submits a form."
        },
        %Meta.PartAttr{
          name: "aria-label",
          value: "string",
          description: "The accessible name from `label` when `copy` is set."
        }
      ]
    ]
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description: "Moves focus to the button when `copy` is set."
      },
      %Meta.Keyboard{keys: "Enter", description: "Copies the value."},
      %Meta.Keyboard{keys: "Space", description: "Copies the value."}
    ]
  end

  @impl true
  def states do
    [
      %Meta.State{
        name: "success",
        description: "Applied briefly after a successful copy.",
        selector: ~s([data-element="color_swatch"][data-state="success"])
      },
      %Meta.State{
        name: "error",
        description: "Applied briefly after a failed copy.",
        selector: ~s([data-element="color_swatch"][data-state="error"])
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    root = %{
      "data-element" => "color_swatch",
      "data-part" => "root"
    }

    root =
      if assigns.copy do
        value = assigns.value || assigns.color

        root
        |> Map.put("type", "button")
        |> Map.put("data-copy", true)
        |> Map.put("aria-label", assigns.label || "Copy #{value || "color"}")
        |> Field.put_present("data-copy-value", value)
      else
        root
      end

    %{root: root}
  end

  @doc false

  attr :flint_parts, :map, default: nil, doc: false

  attr :color, :string,
    default: nil,
    doc:
      "Any CSS color value, such as `#1D72FE` or `var(--fl-color-pink-500)`. Applied as an inline background and published as `--fl-color-swatch-color`."

  attr :copy, :boolean,
    default: false,
    doc:
      "Whether the swatch renders as a button that copies `value` (or `color`) to the clipboard. Needs the bundled `flint.js`."

  attr :value, :string,
    default: nil,
    doc: "The text to copy when `copy` is set. Defaults to `color`."

  attr :label, :string,
    default: nil,
    doc:
      "The accessible name of the copy button, rendered as `aria-label`. Defaults to `\"Copy <value>\"`. A caller-supplied `aria-label` overrides it."

  attr :style, :string,
    default: nil,
    doc: "Additional inline styles, merged after the color background."

  attr :rest, :global, doc: "Additional HTML attributes."

  slot :inner_block,
    doc:
      "Content rendered inside the swatch, such as an icon or a short label. Keep it presentational when `copy` is set."

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :swatch_style, swatch_style(assigns))

    ~H"""
    <.dynamic_tag
      tag_name={if @copy, do: "button", else: "span"}
      {@rest}
      {@flint_parts[:root]}
      style={@swatch_style}
    >
      {render_slot(@inner_block)}
    </.dynamic_tag>
    """
  end

  defp swatch_style(assigns) do
    color_style =
      if assigns.color do
        "--fl-color-swatch-color: #{assigns.color}; background: var(--fl-color-swatch-color)"
      end

    [color_style, assigns.style]
    |> Enum.reject(&is_nil/1)
    |> Enum.join("; ")
    |> case do
      "" -> nil
      style -> style
    end
  end
end
