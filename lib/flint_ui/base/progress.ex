defmodule FlintUI.Base.Progress do
  @moduledoc """
  Shows how far along a task or operation has progressed.

  The bar fills by the ratio of `value` to `max`. `max` defaults to 100, and the
  component clamps `value` to the range, so a server-side count can be passed
  directly:

      <.progress value={@completed} max={@total} label="Files processed" show_status />

  Omit `value` to render an indeterminate bar, for work that has started but
  cannot report a percentage:

      <.progress label="Uploading" />

  The root is a `div` with the `progressbar` role rather than a native
  `<progress>` element, so the track and status can be themed consistently. The
  ARIA value attributes keep the same semantics.

  ## Steps

  `max` also accepts a list of step labels. The last label is the maximum, so
  the labels spread evenly from 0% to 100%: five labels run from 0 to 4, so
  `value={3}` fills 75% and shows the fourth label under the bar:

      <.progress
        value={@step}
        max={["Waiting", "Cloning", "Migrating", "Deploying", "Done"]}
        label="Deployment"
      />

  The active label replaces the percentage in `aria-valuetext`, so assistive
  technology hears the current step instead of a ratio the labels already
  describe. The labels are decorative and hidden from assistive technology.
  Fractional values sit in the step they have reached, so `3.9` still shows the
  fourth label. Steps are shown only while the value is known.

  ## Status

  `show_status` renders the rounded percentage in the label row above the bar,
  aligned to the right; `label` sits on the left of the same row. With no
  `label`, the status sits alone at the right. The root also exposes
  `aria-valuetext` with the same percentage, so assistive technology hears
  "40%" even when `max` is not 100. The visible status is decorative and hidden
  from assistive technology, since the progressbar already announces its value.

  Pass a `:status` slot to replace the percentage with custom content; the slot
  renders even when `show_status` is false and stays readable to assistive
  technology. The default percentage is decorative, because the root already
  announces the value.

  ## Orientation

  `orientation="vertical"` puts the track on its side, filling from the bottom.
  The default height is ten rems; set a height with `class` or `style` when the
  surrounding layout needs a different length.

  The styled theme is CSS-only. On the generated component, `striped` adds a
  static diagonal pattern and `animated` scrolls it; `animated` implies the
  pattern. The `indeterminate` prop chooses the motion for a value-less bar:
  carousel (the default), swing, or elastic. The theme respects
  `prefers-reduced-motion`: the motion becomes a static full bar and the stripes
  stop scrolling.

  ## Accessibility

  The root is a `progressbar` with `aria-valuemin`, `aria-valuemax`, and
  `aria-valuenow`; `aria-valuetext` carries the percentage, or the active step
  label when `max` is a list. An indeterminate bar omits `aria-valuenow` and
  `aria-valuetext`. The track, segment, status, and steps are decorative.

  `label` renders as visible text above the bar and names the bar through
  `aria-labelledby`. When a visible heading already names the task, pass
  `aria-labelledby` through the rest attributes instead. Without either, the bar
  has no accessible name, so always give it one. A caller-supplied `aria-label`
  also wins over the generated label reference.

  Never rely on color alone to show the value: keep the label or surrounding
  text meaningful, and show the status when the percentage matters.

  ## Keyboard

  The progress bar is not interactive and adds no keyboard behavior. It is never
  focusable.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "progress", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc: "Identifies the progress root, which carries the progressbar role."
        },
        %{name: "role", value: "\"progressbar\"", doc: "Exposes the value as a progress bar."},
        %{name: "aria-valuemin", value: "0", doc: "The bottom of the scale."},
        %{
          name: "aria-valuemax",
          value: "number",
          doc: "The value that represents completion, from `max`."
        },
        %{
          name: "aria-valuenow",
          value: "number",
          doc: "The current value. Omitted while the bar is indeterminate."
        },
        %{
          name: "aria-valuetext",
          value: "string",
          doc: "The current value as a rounded percentage, such as `40%`, or the active step label
            when `max` is a list. Omitted while the bar is indeterminate."
        },
        %{
          name: "aria-labelledby",
          value: "string",
          doc:
            "The id of the visible label, set from `label`. A caller-supplied `aria-label` or `aria-labelledby` wins."
        },
        %{
          name: "aria-orientation",
          value: "vertical",
          doc: "Present only on a vertical bar; horizontal is the progressbar default."
        },
        %{
          name: "[data-orientation]",
          value: "\"horizontal\" | \"vertical\"",
          doc: "The layout direction the theme uses."
        },
        %{
          name: "[data-state]",
          value: "indeterminate",
          doc: "Present only while no `value` is set."
        }
      ],
      header: [
        %{
          name: "[data-part]",
          value: "header",
          doc:
            "The row above the bar that holds the visible label and the status. Rendered only when one of them has content."
        }
      ],
      label: [
        %{
          name: "[data-part]",
          value: "label",
          doc: "The visible label text at the inline start of the header, set from `label`."
        },
        %{
          name: "id",
          value: "string",
          doc: "The label id, referenced by the root's `aria-labelledby`."
        }
      ],
      status: [
        %{
          name: "[data-part]",
          value: "status",
          doc:
            "The rounded percentage at the inline end of the header when `show_status` is set and the
            value is known, or custom content from the `:status` slot."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "Present when the status is the default percentage, which repeats
            the value the root announces. A custom status is readable."
        }
      ],
      track: [
        %{name: "[data-part]", value: "track", doc: "The visual rail that bounds the fill."},
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The rail is decorative; the root carries the value."
        }
      ],
      segment: [
        %{name: "[data-part]", value: "segment", doc: "The filled part of the rail."},
        %{
          name: "style",
          value: "string",
          doc: "The server-rendered fill size, as `inline-size` for a horizontal bar or
            `block-size` for a vertical bar. Omitted while indeterminate."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The fill is decorative; the root carries the value."
        }
      ],
      steps: [
        %{
          name: "[data-part]",
          value: "steps",
          doc: "The row of step labels under the bar, rendered only when `max` is a list."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The labels repeat the step the progressbar announces as its value text."
        }
      ],
      step: [
        %{
          name: "[data-part]",
          value: "step",
          doc:
            "One step label. The theme shows the active label and keeps the rest for the crossfade."
        },
        %{
          name: "[data-active]",
          value: "boolean",
          doc: "Present only on the label for the step that contains the current value."
        }
      ]
    ],
    states: [
      {"indeterminate",
       attr: "[data-state]",
       value: "indeterminate",
       doc: "No value is known, so the bar animates instead of filling."},
      {"active step",
       attr: "[data-active]",
       part: :step,
       doc: "Marks the step label that contains the current value."}
    ]
  ]

  alias FlintUI.{API, ProgressScale}

  @impl true
  def meta do
    %Meta{
      name: :progress,
      type: :feedback,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    derived = resolve(assigns)
    label = present_label(assigns)
    label_id = label && label_id(assigns)
    custom_status = custom_status?(assigns)

    value_attrs =
      if derived.indeterminate do
        %{}
      else
        %{
          "aria-valuenow" => ProgressScale.format_number(derived.value),
          "aria-valuetext" => derived.value_text
        }
      end

    root =
      Map.merge(
        %{
          "data-element" => "progress",
          "data-part" => "root",
          "role" => "progressbar",
          "aria-valuemin" => "0",
          "aria-valuemax" => ProgressScale.format_number(derived.max),
          "aria-labelledby" => if(label_id && !caller_aria_label?(assigns), do: label_id),
          "aria-orientation" => if(derived.orientation == "vertical", do: "vertical"),
          "data-orientation" => derived.orientation,
          "data-state" => if(derived.indeterminate, do: "indeterminate")
        },
        value_attrs
      )

    status =
      %{"data-part" => "status"}
      |> then(fn attrs ->
        if custom_status, do: attrs, else: Map.put(attrs, "aria-hidden", "true")
      end)

    %{
      root: root,
      header: %{
        "data-part" => "header"
      },
      label: %{
        "data-part" => "label",
        "id" => label_id
      },
      status: status,
      track: %{
        "data-part" => "track",
        "aria-hidden" => "true"
      },
      segment: %{
        "data-part" => "segment",
        "style" => derived.segment_style,
        "aria-hidden" => "true"
      },
      steps: %{
        "data-part" => "steps",
        "aria-hidden" => "true"
      },
      step: %{
        "data-part" => "step"
      }
    }
  end

  # The public attrs are also the docs API, so keep `doc: false` on internal
  # connectors only.
  @doc false

  schema_attrs(:render,
    attrs: [
      # The styled wrapper puts its presentational hooks and the raw color's inline
      # input on the progress root. This connector is internal.
      %{name: :root_attrs, type: :map, default: %{}, doc: false},
      %{
        name: :value,
        type: :any,
        doc: "The current value, from `0` to `max`. Accepts a number or a numeric string.
          Omit it to render an indeterminate bar."
      },
      %{
        name: :max,
        type: :any,
        default: 100,
        doc:
          "The value that represents completion. Accepts a number, a numeric string, or a list of step labels.
          With a list, the last label is the maximum: the labels spread from 0% to 100%, and the active
          label becomes the value text. Values above the scale are clamped,
          and a non-positive maximum falls back to 100."
      },
      %{
        name: :label,
        type: :string,
        default: nil,
        doc: "The visible label above the bar. It also names the bar through `aria-labelledby`.
          Use it when no visible heading names the task; when a heading already does,
          pass `aria-labelledby` through the rest attributes instead."
      },
      %{
        name: :orientation,
        type: :string,
        default: "horizontal",
        values: ~w(horizontal vertical),
        doc:
          "The layout direction. A vertical bar fills from the bottom and defaults to ten rems tall."
      },
      %{
        name: :show_status,
        type: :boolean,
        default: false,
        doc:
          "Whether to show the rounded percentage in the header above the bar, aligned to the right.
          Hidden while the bar is indeterminate. A `:status` slot replaces the percentage."
      },
      %{name: :class, type: :any, default: nil, doc: "Additional classes for the progress root."},
      %{
        name: :rest,
        type: :global,
        doc: "Additional HTML attributes, rendered on the progress root."
      }
    ],
    slots: [
      %{
        name: :status,
        doc: "Custom content for the status above the bar. Replaces the rounded
          percentage and renders even when `show_status` is false."
      }
    ]
  )

  @impl true
  def render(assigns) do
    derived = resolve(assigns)
    label = present_label(assigns)
    custom_status = custom_status?(assigns)
    status_text = if assigns.show_status and not derived.indeterminate, do: derived.percent_label
    show_header? = label || custom_status || status_text

    assigns =
      assigns
      |> assign(:label, label)
      |> assign(:custom_status, custom_status)
      |> assign(:status_text, status_text)
      |> assign(:show_header?, show_header?)
      |> assign(:steps, derived.steps)
      |> assign(:active_step, derived.active_step)

    ~H"""
    <div {@rest} {@flint_parts[:root]} {@root_attrs} class={@class}>
      <div :if={@show_header?} {@flint_parts[:header]}>
        <div :if={@label} {@flint_parts[:label]}>{@label}</div>
        <div :if={@custom_status || @status_text} {@flint_parts[:status]}>
          <%= if @custom_status do %>
            {render_slot(@status)}
          <% else %>
            {@status_text}
          <% end %>
        </div>
      </div>
      <div {@flint_parts[:track]}>
        <div {@flint_parts[:segment]}></div>
      </div>
      <div :if={@steps} {@flint_parts[:steps]}>
        <div
          :for={{label, index} <- Enum.with_index(@steps)}
          {@flint_parts[:step]}
          data-active={index == @active_step}
        >
          {label}
        </div>
      </div>
    </div>
    """
  end

  defp custom_status?(assigns) do
    Map.get(assigns, :status, []) not in [nil, []]
  end

  # Everything the markup needs, resolved once from assigns.
  defp resolve(assigns) do
    orientation = Map.get(assigns, :orientation, "horizontal")
    derived = ProgressScale.resolve(Map.get(assigns, :value), Map.get(assigns, :max))

    Map.merge(derived, %{
      orientation: orientation,
      segment_style: segment_style(orientation, derived.percent)
    })
  end

  defp present_label(assigns) do
    case Map.get(assigns, :label) do
      label when is_binary(label) and label != "" -> label
      _ -> nil
    end
  end

  # A caller id makes the label id stable across updates; otherwise a generated
  # id keeps the label reference unique on the page.
  defp label_id(assigns) do
    case caller_rest(assigns, :id) do
      id when is_binary(id) and id != "" -> id <> "-label"
      _ -> API.use_id("fl-progress-label")
    end
  end

  defp caller_aria_label?(assigns) do
    caller_rest(assigns, :"aria-label") not in [nil, ""]
  end

  defp caller_rest(assigns, key) do
    rest = Map.get(assigns, :rest, %{})
    Map.get(rest, key) || Map.get(rest, to_string(key))
  end

  defp segment_style(_orientation, nil), do: nil

  defp segment_style("vertical", percent),
    do: "block-size: #{ProgressScale.format_number(percent)}%"

  defp segment_style(_orientation, percent),
    do: "inline-size: #{ProgressScale.format_number(percent)}%"
end
