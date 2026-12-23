defmodule FlintUI.Base.Modal do
  @moduledoc """
  A modal dialog that interrupts the page for a focused task or confirmation.

  Use a modal for a task that needs the user's full attention: a form, a
  destructive confirmation, or a short flow that should not be interrupted. Use
  `FlintUI.Base.popover` for a surface anchored to a trigger, and
  `FlintUI.Base.dropdown` for a compact list of actions.

  The component renders a native `<dialog>` element and opens it with
  `showModal/1`. The browser owns modality: the dialog joins the top layer, the
  rest of the page becomes inert, focus is contained, and `Escape` is reported
  through the dialog's `cancel` event. That is why a modal is opened from
  JavaScript, either by a command or by a `data-modal-toggle` control, both
  handled by the hook. `mix flint.setup` installs the hook with the rest of the
  theme.

  The dialog is only the positional shell. Its surface is a nested
  `FlintUI.Base.card`: the card supplies the header, body, footer, dividers, and
  banded regions, and the styled layer maps the modal's `body` and `spacing`
  props onto it. A dialog therefore gets the card's surface treatments without
  reimplementing them, and `body="separated-footer"` gives the footer a tinted
  band.

  ## Examples

  Open a modal from a control anywhere on the page with `open_modal/2`:

      <FlintUI.Base.button phx-click={FlintUI.Base.open_modal("invite")}>Invite</FlintUI.Base.button>

      <FlintUI.Base.modal id="invite">
        <:title>Invite teammate</:title>
        <:description>Send an invitation to join the workspace.</:description>

        <FlintUI.Base.input name="email" type="email" label="Email" />

        <:footer>
          <FlintUI.Base.button phx-click={FlintUI.Base.close_modal("invite")}>Cancel</FlintUI.Base.button>
        </:footer>
      </FlintUI.Base.modal>

  A control with `data-modal-toggle="invite"` toggles the same modal without a
  server round trip. The hook keeps the control's `aria-expanded` in sync and
  returns focus to it when the modal closes.

  The `:title` slot is the dialog's heading and its accessible name. The
  `:description` slot carries supporting text and is wired as the dialog's
  description. Both are optional, but give the dialog a name with a title or
  `aria_label`/`aria_labelledby`.

  A confirmation is the same component with `role="alertdialog"`, no backdrop
  dismissal, and explicit focus on the least destructive action:

      <FlintUI.Base.modal
        id="archive"
        role="alertdialog"
        show_close={false}
        close_on_backdrop={false}
      >
        <:title>Archive project?</:title>
        <:description>You can restore it from the trash within 30 days.</:description>

        <:footer>
          <FlintUI.Base.button autofocus phx-click={FlintUI.Base.close_modal("archive")}>
            Cancel
          </FlintUI.Base.button>
          <FlintUI.Base.button color="danger">Archive</FlintUI.Base.button>
        </:footer>
      </FlintUI.Base.modal>

  ## Forms

  The dialog is rendered where you write it; it is not portalled. A modal
  rendered inside a form can therefore submit that form, including its fields.
  A modal with its own form should be rendered outside any enclosing form,
  because forms cannot nest. Use the `form` attribute on a footer control when
  the control sits outside the form it submits.

  The built-in close button is always `type="button"`, so it never submits an
  enclosing form.

  ## Controlled state

  `opened` is the initial open state and remains a server-driven input: changing
  it after mount opens or closes the modal. User opens and closes are
  client-side until the server renders a different value. Set `on_open`,
  `on_close`, or `on_toggle` to push the new state to the server. The
  payload is a map with the modal's `id` and `open` state.

  Server-driven changes do not push those events back to the server, so a
  delayed prompt opened from `handle_info/2` does not echo its own open. The
  `fl:modal:change` DOM event still fires on every state change.

  ## Accessibility

  The root is a native `<dialog>` opened with `showModal/1`:

    * the dialog is rendered in the top layer, so an `overflow: hidden`
      ancestor cannot clip it and a sibling's `z-index` cannot cover it;
    * every element outside the dialog is made inert by the browser;
    * focus is contained inside the dialog while it is open;
    * closing returns focus to the element that opened it.

  The root carries `aria-modal="true"`. Use `role="alertdialog"` for a
  confirmation that requires an explicit response. The title slot renders an
  `h2`; a dialog is a sectioning root, so its heading does not disturb the
  page's heading outline.

  While closed, the dialog is `display: none`, so it is neither exposed nor
  focusable. Give it an accessible name with `:title`, `aria_label`, or
  `aria_labelledby`, and an optional description with `:description` or
  `aria_describedby`.

  Opening focuses the first `[autofocus]` element, then the first focusable
  element, then the content container. Put `autofocus` on the element the user
  should interact with immediately, such as the first field or the Cancel button
  of a confirmation.

  A modal locks page scroll by default so the page behind it cannot move. Set
  `lock_scroll` to `false` when the dialog is embedded in a scrolling region
  that must keep scrolling.

  ## Keyboard

  - `Escape` - closes the modal and returns focus to the element that opened it,
    unless `close_on_esc` is `false`.
  - `Tab` / `Shift+Tab` - moves focus through the dialog. Focus wraps inside it
    while the dialog is modal.
  - `Enter` / `Space` - activates the focused control, including a
    `data-modal-toggle` control or the built-in close button.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "id",
          value: "string",
          doc: "The stable DOM id that opens and closes the modal by command."
        },
        %{
          name: "phx-hook",
          value: "FlintUI.Modal",
          doc: "The JS hook that opens the dialog, focuses it, and manages dismissal."
        },
        %{name: "[data-element]", value: "modal", doc: "Identifies the component type."},
        %{
          name: "[data-part]",
          value: "root",
          doc:
            "Identifies the dialog element, which is the positioning shell. The surface is the nested card."
        },
        %{
          name: "[data-state]",
          value: "\"open\" | \"closed\"",
          doc: "Current open/closed state, managed by the hook."
        },
        %{
          name: "[data-opened]",
          value: "\"true\" | \"false\"",
          doc:
            "The server-driven open input. The hook applies it on mount and whenever the value changes."
        },
        %{
          name: "[data-close-on-esc]",
          value: "boolean",
          doc: "Present when `Escape` closes the modal."
        },
        %{
          name: "[data-close-on-backdrop]",
          value: "boolean",
          doc: "Present when a backdrop click closes the modal."
        },
        %{
          name: "[data-lock-scroll]",
          value: "boolean",
          doc: "Present when the hook locks page scroll while the modal is open."
        },
        %{
          name: "[data-on-open]",
          value: "string",
          doc: "Server event pushed when the modal opens."
        },
        %{
          name: "[data-on-close]",
          value: "string",
          doc: "Server event pushed when the modal closes."
        },
        %{
          name: "[data-on-toggle]",
          value: "string",
          doc: "Server event pushed on every open or close."
        },
        %{
          name: "role",
          value: "\"dialog\" | \"alertdialog\"",
          doc: "The dialog role. Use `alertdialog` for a confirmation."
        },
        %{
          name: "aria-modal",
          value: "true",
          doc: "Tells assistive technology that the dialog is modal."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "An explicit accessible name from the `aria_label` attribute."
        },
        %{
          name: "aria-labelledby",
          value: "string",
          doc:
            "An explicit name from `aria_labelledby`, or the generated title id when a title slot is present."
        },
        %{
          name: "aria-describedby",
          value: "string",
          doc:
            "An explicit description from `aria_describedby`, or the generated description id when a description slot is present."
        }
      ],
      content: [
        %{
          name: "[data-part]",
          value: "content",
          doc:
            "Identifies the focusable layout container inside the dialog. It wraps the card surface and carries the fallback focus target."
        },
        %{
          name: "tabindex",
          value: "-1",
          doc: "Lets the content receive focus when the dialog contains no focusable element."
        }
      ],
      header: [
        %{
          name: "[data-part]",
          value: "header",
          doc: "The nested card's header region, wrapping the title and description."
        }
      ],
      title: [
        %{
          name: "[data-part]",
          value: "title",
          doc: "The nested card's title, rendered as the modal heading."
        },
        %{
          name: "id",
          value: "string",
          doc: "The heading id, used as the dialog's `aria-labelledby`."
        }
      ],
      description: [
        %{
          name: "[data-part]",
          value: "description",
          doc: "The nested card's description, the supporting text under the title."
        },
        %{
          name: "id",
          value: "string",
          doc: "The description id, used as the dialog's `aria-describedby`."
        }
      ],
      body: [
        %{
          name: "[data-part]",
          value: "body",
          doc: "The nested card's body region, which scrolls inside the dialog."
        }
      ],
      section: [
        %{
          name: "[data-part]",
          value: "section",
          doc:
            "The nested card's body section holding the default slot. The `padded` setting comes from the card."
        },
        %{
          name: "[data-padded]",
          value: "boolean",
          doc:
            "Present when the section carries the card inset, from the card's `padded` setting."
        }
      ],
      footer: [
        %{
          name: "[data-part]",
          value: "footer",
          doc: "The nested card's footer region holding the actions."
        }
      ],
      footer_actions: [
        %{
          name: "[data-part]",
          value: "footer-actions",
          doc:
            "The nested card's actions row. The modal's `:footer` slot renders here, aligned to the end."
        }
      ],
      close: [
        %{
          name: "[data-element]",
          value: "close_button",
          doc: "The built-in close control, rendered by `FlintUI.Base.close_button`."
        },
        %{
          name: "[data-part]",
          value: "close",
          doc:
            "The modal's part on the nested close button. The close button keeps its own `data-element` and accessible name."
        },
        %{
          name: "phx-click",
          value: "Phoenix.LiveView.JS",
          doc: "Dispatches the `close` command to the closest modal."
        }
      ]
    ],
    states: [
      {"open", attr: "[data-state]", value: "open", doc: "The modal is open."},
      {"closed", attr: "[data-state]", value: "closed", doc: "The modal is closed."}
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :modal,
      type: :overlay,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{
        keys: "Escape",
        description:
          "Closes the modal and returns focus to the element that opened it, unless `close_on_esc` is `false`."
      },
      %Meta.Keyboard{
        keys: "Tab | Shift+Tab",
        description: "Moves focus through the dialog. Focus wraps inside a modal dialog."
      },
      %Meta.Keyboard{
        keys: "Enter / Space",
        description: "Activates the focused control, including the built-in close button."
      }
    ]
  end

  @impl true
  def commands do
    [
      %Meta.Command{
        name: "open",
        doc: "Opens the modal.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "close",
        doc: "Closes the modal.",
        result: "`open` boolean state."
      },
      %Meta.Command{
        name: "toggle",
        doc: "Toggles the modal.",
        result: "`open` boolean state."
      }
    ]
  end

  @impl true
  def events do
    [
      %Meta.Event{
        name: "fl:modal:change",
        source: :client,
        doc:
          "Dispatched on the dialog whenever the open state changes. Bubbles up the DOM. The event `detail` is a map with a `state` key (`\"open\"` or `\"closed\"`)."
      }
    ]
  end

  @impl true
  def build_attrs(assigns) do
    id = assigns.id
    title_id = "#{id}-title"
    description_id = "#{id}-description"
    title? = slot_present?(assigns, :title)
    description? = slot_present?(assigns, :description)

    labelledby =
      assigns.aria_labelledby ||
        if(is_nil(assigns.aria_label) and title?, do: title_id, else: nil)

    describedby =
      assigns.aria_describedby || if(description?, do: description_id, else: nil)

    %{
      root: %{
        "id" => id,
        "phx-hook" => "FlintUI.Modal",
        "data-element" => "modal",
        "data-part" => "root",
        "data-state" => "closed",
        "data-opened" => to_string(assigns.opened),
        "data-close-on-esc" => assigns.close_on_esc,
        "data-close-on-backdrop" => assigns.close_on_backdrop,
        "data-lock-scroll" => assigns.lock_scroll,
        "data-on-open" => assigns.on_open,
        "data-on-close" => assigns.on_close,
        "data-on-toggle" => assigns.on_toggle,
        "role" => assigns.role,
        "aria-modal" => "true",
        "aria-label" => assigns.aria_label,
        "aria-labelledby" => labelledby,
        "aria-describedby" => describedby
      },
      content: %{
        "data-part" => "content",
        "tabindex" => "-1"
      },
      close: %{
        "data-part" => "close",
        "phx-click" => close_click()
      }
    }
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      # The styled wrapper supplies the nested card's visual hooks. It is an
      # internal connector, like `flint_parts`, so it stays out of the public API.
      %{name: :card_attrs, type: :map, default: %{}, doc: false},
      %{
        name: :id,
        type: :string,
        required: true,
        doc:
          "The stable DOM id. A modal has no trigger to derive a handle from, so it is required for `open_modal/2`, `close_modal/2`, and the server events."
      },
      %{
        name: :opened,
        type: :boolean,
        default: false,
        doc:
          "The initial open state. Changing it after mount opens or closes the modal, so the server can drive it too."
      },
      %{
        name: :role,
        type: :string,
        default: "dialog",
        values: ~w(dialog alertdialog),
        doc:
          "The dialog role. Use `alertdialog` for a confirmation that requires an explicit response."
      },
      %{
        name: :show_close,
        type: :boolean,
        default: true,
        doc:
          "Whether to render the built-in close button. Keep it unless the dialog provides its own dismissal controls."
      },
      %{
        name: :close_label,
        type: :string,
        default: "Close",
        doc: "The accessible name for the built-in close button."
      },
      %{
        name: :close_on_esc,
        type: :boolean,
        default: true,
        doc: "Whether pressing `Escape` closes the modal."
      },
      %{
        name: :close_on_backdrop,
        type: :boolean,
        default: true,
        doc: "Whether clicking the backdrop outside the dialog closes the modal."
      },
      %{
        name: :lock_scroll,
        type: :boolean,
        default: true,
        doc:
          "Whether to lock page scroll while the modal is open. Set it to `false` when the dialog lives in a scrolling region that must keep scrolling."
      },
      %{
        name: :on_open,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when the modal opens. The payload is a map with `id` and `open`."
      },
      %{
        name: :on_close,
        type: :string,
        default: nil,
        doc:
          "The server event pushed when the modal closes. The payload is a map with `id` and `open`."
      },
      %{
        name: :on_toggle,
        type: :string,
        default: nil,
        doc:
          "The server event pushed on every open or close. The payload is a map with `id` and `open`."
      },
      %{
        name: :aria_label,
        type: :string,
        default: nil,
        doc:
          "An accessible name for the dialog, applied as `aria-label`. Use it when the title slot is not a good name. It suppresses the generated title reference."
      },
      %{
        name: :aria_labelledby,
        type: :string,
        default: nil,
        doc:
          "The DOM id of an element that names the dialog, applied as `aria-labelledby`. Takes precedence over the generated title id."
      },
      %{
        name: :aria_describedby,
        type: :string,
        default: nil,
        doc:
          "The DOM id of an element that describes the dialog, applied as `aria-describedby`. Takes precedence over the generated description id."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :title, doc: "The dialog heading. It renders as an `h2` and names the dialog."},
      %{
        name: :description,
        doc: "Supporting text rendered under the title. It becomes the dialog's description."
      },
      %{name: :inner_block, doc: "The dialog body."},
      %{
        name: :footer,
        doc:
          "Actions rendered at the end of the card's footer. `footer_layout` spreads them across the footer or stacks them on their own full-width lines, primary first."
      },
      %{
        name: :close,
        doc:
          "Content for the close button. The styled wrapper supplies a close icon; the unstyled base falls back to a multiplication glyph."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <dialog {@rest} {@flint_parts[:root]}>
      <div {@flint_parts[:content]}>
        <FlintUI.Base.card
          title_id={"#{@id}-title"}
          title_as="h2"
          description_id={"#{@id}-description"}
          {@card_attrs}
        >
          <:title>{render_slot(@title)}</:title>
          <:description>{render_slot(@description)}</:description>
          <:footer_actions>{render_slot(@footer)}</:footer_actions>
          {render_slot(@inner_block)}
        </FlintUI.Base.card>
        <FlintUI.Base.close_button
          :if={@show_close}
          label={@close_label}
          {@flint_parts[:close]}
        >
          {render_slot(@close)}
        </FlintUI.Base.close_button>
      </div>
    </dialog>
    """
  end

  ## JS Helpers

  @doc """
  Opens the modal with the given DOM id from a `Phoenix.LiveView.JS` command.

  The command targets the modal root:

      <FlintUI.Base.button phx-click={FlintUI.Base.open_modal("invite")}>Invite</FlintUI.Base.button>
  """
  def open_modal(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :modal, id, :open)
  end

  @doc """
  Closes the modal with the given DOM id from a `Phoenix.LiveView.JS` command.

  The close button and any footer control can use it:

      <FlintUI.Base.button phx-click={FlintUI.Base.close_modal("invite")}>Cancel</FlintUI.Base.button>
  """
  def close_modal(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :modal, id, :close)
  end

  @doc """
  Toggles the modal with the given DOM id from a `Phoenix.LiveView.JS` command.
  """
  def toggle_modal(target \\ %JS{}, id) do
    FlintUI.Command.dispatch(target, :modal, id, :toggle)
  end

  defp close_click do
    FlintUI.Command.dispatch(%JS{}, :modal, nil, :close, %{},
      to: {:closest, ~s([data-element="modal"])}
    )
  end

  defp slot_present?(assigns, name) do
    case Map.get(assigns, name) do
      nil -> false
      [] -> false
      _ -> true
    end
  end
end
