defmodule FlintUI.Base.Toaster do
  @moduledoc """
  The fixed stack that owns toast behavior and renders flash messages.

  Mount one toaster in the layout, inside the LiveView:

      <FlintUI.Base.toaster flash={@flash} />

  Render it once per page. It renders ordinary `:info` and `:error` flash as
  toasts, and every entry under the `flint_toast:` prefix created by
  `FlintUI.Toast.put_toast/3`. Pass `flash_keys` to add or remove ordinary
  keys, or `:all` to show everything (including the login `:email` key that
  `phx.gen.auth` stores in flash).

      <FlintUI.Base.toaster flash={@flash} flash_keys={[:info, :error, :success, :warning]} />

  The `:inner_block` slot holds hand-written toasts. The stack's hook manages
  their timers and dismissal too; pass `on_dismiss` when the server owns their
  state.

  ## Positions

  `position` anchors the stack: `top-start`, `top-center`, `top-end`,
  `bottom-start`, `bottom-center`, or `bottom-end`. The default is `top-end`.
  Positions are logical, so they follow writing direction.

  ## Stacking

  By default the stack is a deck: only the newest toast is open and the older
  ones sit behind it as slim, scaled layers. Hovering or focusing the stack fans
  every toast out into the full list, and leaving it tucks them back behind the
  front. Set `stack={false}` to render the flat list at all times.

  The deck is a client behavior, like the timers. Before the hook mounts, the
  server-rendered list is shown in full so a controller page still shows every
  toast.

  ## Behavior

  The `FlintUI.Toaster` hook owns auto-dismiss timers, pause on hover and focus,
  pausing while the tab is hidden, the visible `max`, dismissal, and the stacking
  geometry. It also raises the stack into the browser's top layer with a manual
  popover so toasts stay above native `<dialog>` overlays.

  Timers are a client behavior. A controller-rendered page shows the toasts but
  cannot auto-dismiss or close them until it hydrates as a LiveView. This
  matches the CoreComponents flash behavior.

  ## Accessibility

  The root is a labelled `region`, not a live region; each toast carries its own
  role. The hook never moves focus into the stack. Every toast, including the
  ones tucked behind the front, stays in the accessibility tree and the tab
  order; focusing one opens the deck. Timers pause while the pointer is over the
  stack or focus is inside it, so a keyboard user can reach a close or action
  control before the toast disappears.

  ## Keyboard

  The toaster adds no shortcut of its own. Tab moves into the toasts, which
  opens the deck while focus stays inside it; `Escape` dismisses the focused
  toast.
  """

  use FlintUI.Component

  use FlintUI.Behavior,
    hook: "FlintUI.Toaster",
    commands: [
      show: [
        doc: "Renders a toast from a named template.",
        payload: "`template` string template id.",
        result: "Rendered toast DOM id.",
        helper: :show_toast,
        generate: false
      ],
      dismiss: [
        doc: "Dismisses a toast by logical or DOM id, or the newest toast when omitted.",
        payload: "Optional `id` string and `reason` string.",
        helper: :close_toast,
        generate: false
      ]
    ],
    server_callbacks: [
      on_dismiss: [payload: [:id, :reason]]
    ]

  @flint_schema [
    parts: [
      root: [
        %{
          name: "id",
          value: "string",
          doc: "The DOM id of the stack. Render one toaster per page."
        },
        %{name: "[data-element]", value: "toaster", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the fixed stack root."},
        %{
          name: "phx-hook",
          value: "FlintUI.Toaster",
          doc: "The JS hook that owns timers, pause, dismissal, and the top layer."
        },
        %{
          name: "[data-position]",
          value:
            "\"top-start\" | \"top-center\" | \"top-end\" | \"bottom-start\" | \"bottom-center\" | \"bottom-end\"",
          doc: "The viewport anchor of the stack."
        },
        %{
          name: "[data-max]",
          value: "number",
          doc: "How many toasts stay visible; older ones beyond the cap are dismissed."
        },
        %{
          name: "[data-stack]",
          value: "boolean",
          doc: "Present when the idle stack is a deck that fans out on hover or focus.
            Absent when `stack={false}` renders the flat list."
        },
        %{
          name: "[data-stack-ready]",
          value: "boolean",
          doc: "Set by the hook once the deck geometry is in place. Before it lands
            the server-rendered list stays flat."
        },
        %{
          name: "[data-expanded]",
          value: "boolean",
          doc: "Set by the hook while the deck is fanned out by hover or focus."
        },
        %{
          name: "[data-pause-on-hover]",
          value: "boolean",
          doc: "Present when hovering or focusing the stack pauses every timer."
        },
        %{
          name: "[data-paused]",
          value: "boolean",
          doc: "Set by the hook while timers are paused."
        },
        %{
          name: "popover",
          value: "manual",
          doc:
            "Added by the hook so the stack joins the browser's top layer above native dialogs."
        },
        %{
          name: "role",
          value: "region",
          doc: "A labelled landmark, not a live region; each toast carries its own role."
        },
        %{
          name: "aria-label",
          value: "string",
          doc: "The accessible name of the stack region, from `label`."
        }
      ],
      client_toasts: [
        %{
          name: "id",
          value: "string",
          doc: "Derived from the stack id; the hook clones template toasts into this region."
        },
        %{
          name: "[data-part]",
          value: "client-toasts",
          doc: "The client-owned slot for template clones. `phx-update=\"ignore\"`
            keeps LiveView patches from removing them."
        },
        %{
          name: "phx-update",
          value: "ignore",
          doc: "Keeps LiveView patches from removing the client-owned clones."
        }
      ],
      template: [
        %{name: "[data-part]", value: "template", doc: "Identifies an inert toast blueprint."},
        %{
          name: "[data-toast-template]",
          value: "string",
          doc: "A named inert `<template>` holding a server-rendered
            toast blueprint for `FlintUI.Base.show_toast/2`."
        }
      ]
    ]
  ]

  @impl true
  def meta do
    %Meta{
      name: :toaster,
      type: :feedback,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def build_attrs(assigns) do
    position = assigns.position

    unless position in FlintUI.Toast.positions() do
      raise ArgumentError,
            "invalid toaster position #{inspect(position)}; expected one of #{Enum.join(FlintUI.Toast.positions(), ", ")}"
    end

    duration = assigns.default_duration

    unless is_nil(duration) or (is_integer(duration) and duration > 0) do
      raise ArgumentError,
            "invalid toaster default_duration #{inspect(duration)}; expected a positive integer or nil"
    end

    root = %{
      "id" => assigns.id,
      "data-element" => "toaster",
      "data-part" => "root",
      "data-position" => position,
      "data-max" => to_string(assigns.max),
      "phx-hook" => hook_name(),
      "role" => "region",
      "aria-label" => assigns.label
    }

    root =
      root
      |> maybe_flag("data-pause-on-hover", assigns.pause_on_hover)
      |> maybe_flag("data-stack", assigns.stack)

    %{root: root}
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :id,
        type: :string,
        default: "flint-toaster",
        doc: "The stack's DOM id. Mount one toaster per page."
      },
      %{
        name: :flash,
        type: :map,
        default: %{},
        doc:
          "The `@flash` assign. Ordinary keys listed in `flash_keys` and every `flint_toast:` entry render as toasts."
      },
      %{
        name: :flash_keys,
        type: :any,
        default: [:info, :error],
        doc: "The ordinary flash keys to render, or `:all`. Defaults to `[:info, :error]`
          so keys such as `:email` stay out of the stack."
      },
      %{
        name: :flash_durations,
        type: :map,
        default: %{},
        doc:
          "Auto-dismiss times in milliseconds for ordinary flash keys, such as `%{info: 6_000}`.
          Unlisted keys stay until dismissed."
      },
      %{
        name: :default_duration,
        type: :any,
        default: 5000,
        doc: "Auto-dismiss time in milliseconds for toasts that do not set their own `duration`.
          `nil` keeps them until dismissed. Ordinary flash still uses `flash_durations`."
      },
      %{
        name: :timer_bar,
        type: :boolean,
        default: true,
        doc: "Renders the faint countdown band on every timed toast in the stack. On by default,
          persistent toasts (`duration: nil`) never get a band."
      },
      %{
        name: :swipe,
        type: :boolean,
        default: false,
        doc: "Allows a horizontal swipe to dismiss every dismissible toast in the stack.
          Vertical scrolling stays available."
      },
      %{
        name: :max,
        type: :integer,
        default: 4,
        doc: "How many toasts stay visible. Older toasts beyond the cap are dismissed."
      },
      %{
        name: :pause_on_hover,
        type: :boolean,
        default: true,
        doc: "Whether hovering or focusing the stack pauses every running timer."
      },
      %{
        name: :stack,
        type: :boolean,
        default: true,
        doc: "Collapses the idle stack into a deck and fans it out on hover or focus.
          The newest toast stays open; older ones sit behind it as slim layers.
          Set `false` to keep the flat list at all times."
      },
      %{
        name: :position,
        type: :string,
        values: ~w(top-start top-center top-end bottom-start bottom-center bottom-end),
        default: "top-end",
        doc: "The viewport anchor of the stack."
      },
      %{
        name: :label,
        type: :string,
        default: "Notifications",
        doc: "The accessible name of the stack region."
      },
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{
        name: :inner_block,
        doc: "Hand-written toasts rendered after the flash entries.
          Pass `on_dismiss` when their state lives on the server."
      },
      %{
        name: :template,
        doc: "A named, inert toast blueprint for client-side triggering. `show_toast/2` clones
          it into the live stack.",
        attrs: [
          %{
            name: :id,
            type: :string,
            required: true,
            doc: "The template name `show_toast/2` targets. Must be unique within the stack."
          }
        ]
      }
    ]
  )

  @impl true
  def render(assigns) do
    entries =
      assigns.flash
      |> FlintUI.Toast.entries(
        flash_keys: assigns.flash_keys,
        flash_durations: assigns.flash_durations
      )
      |> Enum.map(&resolve_duration(&1, assigns.default_duration))

    assigns = assign(assigns, :entries, entries)

    ~H"""
    <div {@rest} {@flint_parts[:root]}>
      <FlintUI.Base.toast
        :for={entry <- @entries}
        id={entry.dom_id}
        intent={entry.intent}
        title={entry.title}
        duration={entry.duration}
        dismissible={entry.dismissible}
        on_dismiss={entry.on_dismiss && entry.on_dismiss.event}
        dismiss_params={entry.dismiss_params}
        flash_key={entry.flash_key}
        hide_on_dismiss={entry.hide_on_dismiss}
        progress={entry.progress}
        show_icon={entry.show_icon}
        timer_bar={@timer_bar}
        swipe={@swipe}
        {toast_data_attrs(entry)}
      >
        <:icon :if={is_binary(entry.icon)}>
          <FlintUI.Base.icon name={entry.icon} />
        </:icon>
        <:inline_actions :if={inline_actions(entry) != []}>
          <.toast_action :for={action <- inline_actions(entry)} action={action} />
        </:inline_actions>
        <:actions :if={below_actions(entry) != []}>
          <.toast_action :for={action <- below_actions(entry)} action={action} />
        </:actions>
        {entry.message}
      </FlintUI.Base.toast>
      {render_slot(@inner_block)}
      <div
        id={"#{@id}-client-toasts"}
        data-part="client-toasts"
        phx-update="ignore"
      >
      </div>
      <template
        :for={template <- @template}
        data-part="template"
        data-toast-template={template.id}
      >
        {render_slot(template)}
      </template>
    </div>
    """
  end

  @doc """
  Dispatches the client event that clones a named template toast into the stack.

  The template is server-rendered and inert until this runs, so rich HEEx works
  without building markup in JavaScript. Compose it into a `phx-click` or an
  existing `JS` pipeline:

      <FlintUI.Base.button phx-click={FlintUI.Base.show_toast("copied")}>
        Copy
      </FlintUI.Base.button>

      <FlintUI.Base.button phx-click={JS.push("save_draft") |> FlintUI.Base.show_toast("saving")}>
        Save draft
      </FlintUI.Base.button>

  The template must be declared in the toaster:

      <FlintUI.Base.toaster flash={@flash}>
        <:template id="copied">
          <FlintUI.Base.toast id="copied" intent="success" duration={1_500}>
            Copied to clipboard
          </FlintUI.Base.toast>
        </:template>
      </FlintUI.Base.toaster>
  """
  def show_toast(target \\ %JS{}, id)

  def show_toast(%Phoenix.LiveView.Socket{} = socket, id) when is_binary(id) do
    id = validate_template_id!(id)

    FlintUI.Command.dispatch(socket, :toaster, "flint-toaster", :show, %{template: id})
  end

  def show_toast(%JS{} = js, id) when is_binary(id) do
    id = validate_template_id!(id)

    FlintUI.Command.dispatch(js, :toaster, nil, :show, %{template: id},
      to: "[data-toast-template='#{id}']"
    )
  end

  @doc """
  Dispatches the client event that dismisses a toast.

  Accepts the toast's logical id (`"export-42"`), its DOM id
  (`"flint-toast-export-42"`), or a hand-written toast's DOM id. The toaster
  hook resolves it, so a `phx-click` can clear a toast with no server round
  trip.

      <FlintUI.Base.button phx-click={FlintUI.Base.close_toast("export-42")}>
        Hide
      </FlintUI.Base.button>
  """
  def close_toast(target \\ %JS{}, id)

  def close_toast(%Phoenix.LiveView.Socket{} = socket, id) when is_binary(id) do
    FlintUI.Command.dispatch(socket, :toaster, "flint-toaster", :dismiss, %{
      id: id,
      reason: "closed"
    })
  end

  def close_toast(%JS{} = js, id) when is_binary(id) do
    FlintUI.Command.dispatch(js, :toaster, nil, :dismiss, %{id: id, reason: "closed"},
      to: "[data-element='toaster']"
    )
  end

  @template_id_format ~r/^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$/

  defp validate_template_id!(id) do
    if Regex.match?(@template_id_format, id) do
      id
    else
      raise ArgumentError,
            "invalid toast template id #{inspect(id)}; expected [A-Za-z0-9][A-Za-z0-9_-]{0,63}"
    end
  end

  schema_attrs(:toast_action,
    attrs: [
      %{name: :action, type: :map, required: true, doc: false}
    ]
  )

  def toast_action(assigns) do
    ~H"""
    <FlintUI.Base.button
      data-control
      data-size="sm"
      data-variant={@action.variant}
      data-toast-action={action_kind(@action)}
      data-toast-dismiss={to_string(@action.dismiss)}
      {action_link_attrs(@action)}
      phx-click={action_click(@action)}
    >
      {@action.label}
    </FlintUI.Base.button>
    """
  end

  ## Helpers

  defp resolve_duration(%{duration: :default} = entry, default), do: %{entry | duration: default}
  defp resolve_duration(entry, _default), do: entry

  defp inline_actions(entry), do: Enum.filter(entry.actions, &(&1.position == "inline"))
  defp below_actions(entry), do: Enum.reject(entry.actions, &(&1.position == "inline"))

  # The base toast is unshadowed so a styled wrapper's `shadow={false}` can
  # remove the elevation. Toaster and flash toasts opt into the styled default.
  defp toast_data_attrs(entry) do
    %{:"data-variant" => entry.variant, :"data-shadow" => ""}
    |> maybe_put(:"data-color", entry.color)
  end

  defp action_link_attrs(action) do
    %{}
    |> maybe_put(:href, action.href)
    |> maybe_put(:navigate, action.navigate)
    |> maybe_put(:patch, action.patch)
  end

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, key, value), do: Map.put(map, key, value)

  defp maybe_flag(map, _key, false), do: map
  defp maybe_flag(map, key, true), do: Map.put(map, key, "")

  defp action_kind(%{event: event}) when is_binary(event), do: "event"
  defp action_kind(%{href: href}) when is_binary(href), do: "link"
  defp action_kind(%{navigate: navigate}) when is_binary(navigate), do: "link"
  defp action_kind(%{patch: patch}) when is_binary(patch), do: "link"
  defp action_kind(_action), do: "dismiss"

  defp action_click(%{event: event, params: params}) when is_binary(event) do
    if params == %{} do
      JS.push(event)
    else
      JS.push(event, value: params)
    end
  end

  defp action_click(_action), do: nil
end
