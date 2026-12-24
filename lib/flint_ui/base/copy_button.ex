defmodule FlintUI.Base.CopyButton do
  @moduledoc """
  Renders a button that copies text to the clipboard.

  Use it for short, repeatable actions: copy a code snippet, an API key, a share
  link, or an install command. The button briefly confirms the result, then
  returns to its default state.

      <.copy_button value="mix flint.add copy_button" />

      <.copy_button from="install-command" label="Copy install command">
        Copy install command
      </.copy_button>

  Copying is a client-side action. It needs the bundled `flint.js` and, for the
  Clipboard API, a secure context (HTTPS or `localhost`). When the Clipboard API
  is unavailable, the bundled fallback uses `document.execCommand("copy")`.
  Without the bundle the button is inert; there is no server equivalent.

  ## Sources

  `value` copies a literal string. `from` names the id of an element in the same
  document and takes precedence over `value`; by default it copies that
  element's text content. Set `attribute` to copy one of its attributes instead,
  or `property` to copy a JavaScript property such as an input's `value`.
  `property` wins when both are set. An empty source is an error, not a silent
  no-op.

      <.copy_button from="profile-link" attribute="href" />
      <.copy_button from="email-input" property="value" />

  `label` is the button's accessible name and stays stable across states; the
  outcome is announced separately by a live region. When the button also shows
  visible text, keep `label` equal to that text so the name matches what the
  user sees. The styled wrapper uses `text` as the name when `label` is omitted.

  ## Feedback

  The bundled copy behavior sets `data-state` to `success` or `error` and clears it after
  `feedback_duration` milliseconds. A server render can clear that client state;
  the feedback is best-effort and never changes the source of truth. The
  styled layer swaps the icon for each state. Non-solid variants tint it with
  the success or error text role; solid variants keep the button's label color.
  Announcements are made through one shared, visually-hidden `role="status"`
  region, so the button's name never changes.

  The styled wrapper can also recolor the whole control while the success state
  is visible (`success_color`) and show the same labels in a tooltip
  (`tooltip`) on hover and focus, which is useful for an icon-only button. The
  tooltip follows the copy state without touching `data-state`.

  ## Variants and styling

  The styled wrapper opts into the shared control primitive, so a copy button
  supports the same `variant`, `dashed`, `color`, `size`, `radius`, `pill`,
  `square`, `wide`, `justify`, `depth`, and `inset` props as a button. The
  default is the quiet `ghost` treatment; pass the surrounding variant when the
  copy button joins a group. The shared inputs are `--fl-control-color`,
  `-color-content`, `-text`, `-soft`, and `-soft-border`. See the Button docs
  for the full variant and color contract.

  The base stays unstyled. The styled wrapper adds `data-control`; the copy
  anatomy layers the state stack on top of the shared control.

  ## Accessibility

  Renders a native `<button>` with `type="button"`, so it never submits an
  enclosing form. The button always carries `aria-label`, which keeps the
  accessible name stable while the icon or state content changes. The success
  and error content is decorative and hidden from assistive technology; the
  live region announces the result.

  Do not rely on the icon swap alone to communicate success or failure. The
  default labels are "Copied" and "Copy failed"; customize them with
  `success_label` and `error_label`.

  A disabled button uses the native `disabled` attribute, leaves the tab order,
  and ignores the copy behavior.

  ## Keyboard

  - `Tab` - moves focus to the control. A disabled button leaves the tab order.
  - `Enter` - copies the source.
  - `Space` - copies the source.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{name: "[data-element]", value: "copy_button", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the root element."},
        %{
          name: "[data-copy]",
          value: "boolean",
          doc:
            "Marks the element as a copy trigger. The bundled `flint.js` delegates the copy behavior to it."
        },
        %{
          name: "[data-copy-value]",
          value: "string",
          doc: "The literal text to copy, when `value` is set."
        },
        %{
          name: "[data-copy-from]",
          value: "string",
          doc: "The id of the source element, when `from` is set."
        },
        %{
          name: "[data-copy-attribute]",
          value: "string",
          doc: "The source attribute to copy, when `attribute` is set."
        },
        %{
          name: "[data-copy-property]",
          value: "string",
          doc: "The source JavaScript property to copy, when `property` is set."
        },
        %{
          name: "[data-copy-duration]",
          value: "number",
          doc: "How long the success or error state stays visible, in milliseconds."
        },
        %{
          name: "[data-copy-success-label]",
          value: "string",
          doc: "The message the live region announces after a successful copy."
        },
        %{
          name: "[data-copy-error-label]",
          value: "string",
          doc: "The message the live region announces after a failed copy."
        },
        %{
          name: "[data-state]",
          value: "\"success\" | \"error\"",
          doc:
            "Set by `flint.js` while feedback is visible, then removed. Absence is the idle state."
        },
        %{name: "[data-disabled]", value: "boolean", doc: "Present when `disabled` is set."},
        %{
          name: "type",
          value: "\"button\"",
          doc: "Always renders `button`, so the control never submits a form."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name from `label`. Kept stable while the state content changes."
        },
        %{name: "disabled", value: "boolean", doc: "Disables the button."}
      ],
      states: [
        %{
          name: "[data-part]",
          value: "states",
          doc:
            "The three-state stack. It keeps the button width stable while the idle, success, and error content swap."
        }
      ],
      copy_state: [
        %{
          name: "[data-part]",
          value: "copy_state",
          doc: "The default content, visible while the button is idle."
        }
      ],
      success_state: [
        %{
          name: "[data-part]",
          value: "success_state",
          doc: "The content shown after a successful copy. It is decorative and `aria-hidden`,
            the live region announces the result."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The state content is decorative; the live region announces the result."
        }
      ],
      error_state: [
        %{
          name: "[data-part]",
          value: "error_state",
          doc: "The content shown after a failed copy. It is decorative and `aria-hidden`,
            the live region announces the result."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The state content is decorative; the live region announces the result."
        }
      ]
    ],
    states: [
      {"success",
       attr: "[data-state]", value: "success", doc: "Applied briefly after a successful copy."},
      {"error",
       attr: "[data-state]", value: "error", doc: "Applied briefly after a failed copy."},
      {"disabled", attr: "[data-disabled]", doc: "The button is disabled."}
    ]
  ]

  alias FlintUI.Field

  @impl true
  def meta do
    %Meta{
      name: :copy_button,
      type: :action,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Tab",
        description: "Moves focus to the control. A disabled button leaves the tab order."
      },
      %Meta.Keyboard{keys: "Enter", description: "Copies the source."},
      %Meta.Keyboard{keys: "Space", description: "Copies the source."}
    ]
  end

  @impl true
  def build_attrs(assigns) do
    root =
      %{
        "data-element" => "copy_button",
        "data-part" => "root",
        "aria-label" => assigns.label,
        "data-copy" => true,
        "data-disabled" => assigns.disabled,
        "data-copy-duration" => assigns.feedback_duration,
        "data-copy-success-label" => assigns.success_label,
        "data-copy-error-label" => assigns.error_label
      }
      |> Field.put_present("data-copy-value", assigns.value)
      |> Field.put_present("data-copy-from", assigns.from)
      |> Field.put_present("data-copy-attribute", assigns.attribute)
      |> Field.put_present("data-copy-property", assigns.property)

    %{
      root: root,
      states: %{"data-part" => "states"},
      copy_state: %{"data-part" => "copy_state"},
      success_state: %{"data-part" => "success_state"},
      error_state: %{"data-part" => "error_state"}
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :value,
        type: :string,
        default: nil,
        doc: "The literal text to copy. Ignored when `from` is set."
      },
      %{
        name: :from,
        type: :string,
        default: nil,
        doc:
          "The id of an element to copy from. Takes precedence over `value`. By default the element's text content is copied."
      },
      %{
        name: :attribute,
        type: :string,
        default: nil,
        doc:
          "An attribute name to copy from the `from` element instead of its text content, such as `href` or `value`."
      },
      %{
        name: :property,
        type: :string,
        default: nil,
        doc:
          "A JavaScript property to copy from the `from` element, such as an input's `value`. Takes precedence over `attribute`."
      },
      %{
        name: :label,
        type: :string,
        default: "Copy",
        doc:
          "The accessible name, rendered as `aria-label`. Keep it stable across states,
          the live region announces the result. When the button shows visible text, keep `label` equal to that text.
          The styled wrapper derives the name from `text` when `label` is omitted."
      },
      %{
        name: :success_label,
        type: :string,
        default: "Copied",
        doc: "The message announced after a successful copy."
      },
      %{
        name: :error_label,
        type: :string,
        default: "Copy failed",
        doc: "The message announced after a failed copy."
      },
      %{
        name: :feedback_duration,
        type: :integer,
        default: 2000,
        doc: "How long the success or error state stays visible, in milliseconds."
      },
      %{
        name: :disabled,
        type: :boolean,
        default: false,
        doc: "Whether the button should ignore user interaction."
      },
      %{
        name: :rest,
        type: :global,
        include: ~w(autofocus form tabindex),
        doc: "Additional HTML attributes. A caller-supplied `aria-label` overrides `label`."
      }
    ],
    slots: [
      %{
        name: :inner_block,
        required: true,
        doc: "The default content, shown while the button is idle."
      },
      %{
        name: :success,
        doc: "Decorative content shown after a successful copy. Hidden from assistive technology,
          the live region announces the result."
      },
      %{
        name: :error,
        doc: "Decorative content shown after a failed copy. Hidden from assistive technology,
          the live region announces the result."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <button
      {@rest}
      type="button"
      disabled={@disabled}
      {@flint_parts[:root]}
    >
      <span {@flint_parts[:states]}>
        <span {@flint_parts[:copy_state]}>{render_slot(@inner_block)}</span>
        <span :if={@success != []} {@flint_parts[:success_state]} aria-hidden="true">
          {render_slot(@success)}
        </span>
        <span :if={@error != []} {@flint_parts[:error_state]} aria-hidden="true">
          {render_slot(@error)}
        </span>
      </span>
    </button>
    """
  end
end
