defmodule FlintUI.Base.Toast do
  @moduledoc """
  A single transient notification.

  Use `FlintUI.Base.toast` for one item and `FlintUI.Base.toaster` for the stack that
  positions and dismisses it. Most applications send toasts with
  `FlintUI.Toast.put_toast/3` and never build this component directly; the
  toaster renders it from flash.

  ## Examples

      <FlintUI.Base.toaster id="notifications">
        <FlintUI.Base.toast id="saved" intent="success" title="Changes saved">
          Your profile is up to date.
        </FlintUI.Base.toast>
      </FlintUI.Base.toaster>

  The `title` sits above the default slot. The intent icon is auto by default:
  hidden on `surface`, where the accent edge carries the intent, and shown on
  the other variants. Pass `show_icon` to render it on `surface`, where it
  becomes a large solid intent badge, or `show_icon={false}` to hide it
  everywhere. The `:icon` slot replaces the intent's default icon. The
  `:actions` slot holds controls such as an undo button.

  ## Dismissal

  The toaster's hook owns dismissal. A toast with `dismissible` (the default)
  renders a close button; the hook dismisses it and clears its flash entry.
  A hand-written toast should pass `on_dismiss` so the server can remove it
  from its own state:

      <FlintUI.Base.toast
        id="uploading"
        intent="loading"
        duration={nil}
        on_dismiss="dismiss_upload"
      >
        Uploading…
      </FlintUI.Base.toast>

  ## Accessibility

  The root is a live region. `danger` defaults to `role="alert"` (assertive);
  the other intents default to `role="status"` (polite). Pass `role` yourself to override it.
  `aria-atomic="true"` makes an in-place update announce the whole message rather
  than a fragment. The `loading` intent also sets `aria-busy="true"`.

  The intent icon is decorative and hidden by default; the text carries the
  meaning. Keep the title and body meaningful without the icon or color.
  Do not move focus into a toast when it appears; the close and action
  controls enter the normal tab order only when the user reaches them.

  ## Keyboard

  - `Tab` / `Shift+Tab` - moves focus to the close button and any actions.
  - `Enter` / `Space` - activates the focused control.
  - `Escape` - dismisses the toast while focus is inside it.
  """

  use FlintUI.Component

  @flint_schema [
    parts: [
      root: [
        %{
          name: "id",
          value: "string",
          doc: "The stable DOM id. Required so the toaster can key timers and dismissal."
        },
        %{name: "[data-element]", value: "toast", doc: "Identifies the component type."},
        %{name: "[data-part]", value: "root", doc: "Identifies the toast root element."},
        %{
          name: "[data-intent]",
          value: "\"neutral\" | \"info\" | \"success\" | \"warning\" | \"danger\" | \"loading\"",
          doc: "The semantic intent. It selects the icon, tone, and default role."
        },
        %{
          name: "[data-color]",
          value: "string",
          doc:
            "The tone hook resolved from the intent. A styled `color` or a toast payload color overrides it."
        },
        %{
          name: "[data-duration]",
          value: "number",
          doc: "Auto-dismiss time in milliseconds. Absent when the toast is persistent."
        },
        %{
          name: "[data-flash-key]",
          value: "string",
          doc:
            "The flash key the toaster clears with `lv:clear-flash`. Absent on hand-written toasts."
        },
        %{
          name: "[data-on-dismiss]",
          value: "string",
          doc: "A server event pushed with `%{id: id, reason: reason}` when the toast goes away."
        },
        %{
          name: "[data-dismiss-params]",
          value: "JSON object",
          doc: "Extra payload merged into `on_dismiss`."
        },
        %{
          name: "[data-hide-on-dismiss]",
          value: "boolean",
          doc: "Present when dismissal hides the element instead of removing it.
            Used by the reconnect notices."
        },
        %{
          name: "[data-dismissible]",
          value: "boolean",
          doc: "Present when the toast can be dismissed by the user."
        },
        %{
          name: "[data-swipe]",
          value: "boolean",
          doc: "Present when the toast can be swiped horizontally to dismiss.
            Requires `swipe` and `dismissible`."
        },
        %{
          name: "[data-timer]",
          value: "boolean",
          doc: "Present when the countdown band renders: a timed toast with `timer_bar`."
        },
        %{
          name: "[data-state]",
          value: "\"open\" | \"closing\"",
          doc: "Current state, managed by the toaster hook."
        },
        %{
          name: "[data-stack-depth]",
          value: "number",
          doc: "The toast's distance from the front of a stacked toaster, set by the toaster hook.
            `0` is the open front toast."
        },
        %{
          name: "[data-stack-front]",
          value: "boolean",
          doc: "Present on the newest toast of a stacked toaster, the only one that
            stays open while the deck is idle."
        },
        %{
          name: "role",
          value: "\"alert\" | \"status\"",
          doc:
            "The live-region role. `danger` defaults to `alert`; the other intents default to `status`."
        },
        %{
          name: "aria-atomic",
          value: "true",
          doc: "Announces the whole toast when its text changes in place."
        },
        %{
          name: "aria-busy",
          value: "true",
          doc: "Present on the `loading` intent while the toast works."
        },
        %{
          name: "phx-remove",
          value: "Phoenix.LiveView.JS",
          doc: "Runs the leave animation when the server removes the toast."
        }
      ],
      icon: [
        %{
          name: "[data-part]",
          value: "icon",
          doc: "Identifies the icon region. Rendered only when an icon is present."
        }
      ],
      content: [
        %{
          name: "[data-part]",
          value: "content",
          doc: "Identifies the region wrapping the title, body, and actions."
        }
      ],
      title: [
        %{name: "[data-part]", value: "title", doc: "Identifies the title line."}
      ],
      inline_actions: [
        %{
          name: "[data-part]",
          value: "inline-actions",
          doc: "Actions rendered on the title row. Rendered only when the slot is present."
        }
      ],
      body: [
        %{name: "[data-part]", value: "body", doc: "Identifies the default-slot body."}
      ],
      actions: [
        %{name: "[data-part]", value: "actions", doc: "Identifies the actions region."}
      ],
      progress: [
        %{
          name: "[data-part]",
          value: "progress",
          doc: "The native progress element for a loading or async toast."
        }
      ],
      timer: [
        %{
          name: "[data-part]",
          value: "timer",
          doc: "The countdown band. Rendered only when `timer_bar` is set and the toast is timed."
        },
        %{
          name: "aria-hidden",
          value: "true",
          doc: "The countdown band is decorative."
        },
        %{
          name: "style",
          value: "--fl-toast-timer-duration: <ms>",
          doc: "The countdown duration as a CSS input for the animation."
        }
      ],
      timer_fill: [
        %{
          name: "[data-part]",
          value: "timer-fill",
          doc: "The shrinking fill inside the countdown band. Decorative; `aria-hidden`."
        }
      ],
      close: [
        %{
          name: "[data-element]",
          value: "close_button",
          doc: "The close control, rendered by `FlintUI.Base.close_button`."
        },
        %{
          name: "[data-part]",
          value: "close",
          doc: "The toast's part on the nested close button. The close button keeps its
            own `data-element` and accessible name."
        }
      ]
    ],
    states: [
      {"open",
       attr: "[data-state]",
       value: "open",
       doc: "The toast is visible and its timer is running or paused."},
      {"closing",
       attr: "[data-state]",
       value: "closing",
       doc: "The toast is animating out or waiting for the server to clear it."}
    ]
  ]

  @intents ~w(neutral info success warning danger loading)

  @impl true
  def meta do
    %Meta{
      name: :toast,
      type: :feedback,
      since: "0.1",
      status: :draft
    }
  end

  @impl true
  def keyboard do
    [
      %Meta.Keyboard{keys: "Tab", description: "Moves focus to the close button and actions."},
      %Meta.Keyboard{
        keys: "Shift+Tab",
        description: "Moves focus to the previous control inside the toast."
      },
      %Meta.Keyboard{
        keys: "Enter",
        description: "Activates the focused close button or action."
      },
      %Meta.Keyboard{
        keys: "Space",
        description: "Activates the focused close button or action."
      },
      %Meta.Keyboard{
        keys: "Escape",
        description: "Dismisses the toast while focus is inside it."
      }
    ]
  end

  @impl true
  def build_attrs(%{intent: intent} = assigns) when intent in @intents do
    tone = if intent == "loading", do: "info", else: intent

    root = %{
      "id" => assigns.id,
      "data-element" => "toast",
      "data-part" => "root",
      "data-intent" => intent,
      "data-color" => tone,
      "data-state" => "open",
      "role" => assigns.role || role_for(intent),
      "aria-atomic" => "true",
      "phx-remove" => JS.transition("fl-toast-leave", time: 200)
    }

    root =
      root
      |> maybe_put("data-duration", assigns.duration)
      |> maybe_put("data-flash-key", assigns.flash_key)
      |> maybe_put("data-on-dismiss", assigns.on_dismiss)
      |> maybe_put("data-dismiss-params", dismiss_params(assigns.dismiss_params))
      |> maybe_put("aria-busy", intent == "loading" && "true")
      |> maybe_flag("data-hide-on-dismiss", assigns.hide_on_dismiss)
      |> maybe_flag("data-dismissible", assigns.dismissible)
      |> maybe_flag("data-timer", timer_bar?(assigns.timer_bar, assigns.duration))
      |> maybe_flag("data-swipe", assigns.swipe and assigns.dismissible)

    %{
      root: root,
      icon: %{"data-part" => "icon"},
      content: %{"data-part" => "content"},
      title: %{"data-part" => "title"},
      inline_actions: %{"data-part" => "inline-actions"},
      body: %{"data-part" => "body"},
      actions: %{"data-part" => "actions"},
      progress: %{"data-part" => "progress"},
      timer: %{
        "data-part" => "timer",
        "aria-hidden" => "true",
        "style" => "--fl-toast-timer-duration: #{assigns.duration}ms"
      },
      timer_fill: %{"data-part" => "timer-fill"},
      close: %{"data-part" => "close"}
    }
  end

  def build_attrs(%{intent: intent}) do
    raise ArgumentError,
          "invalid toast intent #{inspect(intent)}; expected one of #{Enum.join(@intents, ", ")}"
  end

  @doc false

  schema_attrs(:render,
    attrs: [
      %{
        name: :id,
        type: :string,
        required: true,
        doc: "The stable DOM id. The toaster keys timers and dismissal by it."
      },
      %{
        name: :intent,
        type: :string,
        values: @intents,
        default: "neutral",
        doc:
          "The semantics of the message: `neutral`, `info`, `success`, `warning`, `danger`, or `loading`.
          It selects the default icon, the tone, and the live-region role."
      },
      %{
        name: :title,
        type: :string,
        default: nil,
        doc: "A title line rendered above the body. The default slot is the body."
      },
      %{
        name: :duration,
        type: :any,
        default: nil,
        doc:
          "Auto-dismiss time in milliseconds. `nil` keeps the toast until it is dismissed or cleared.
          The toaster's hook owns the timer."
      },
      %{
        name: :dismissible,
        type: :boolean,
        default: true,
        doc: "Whether to render the close button."
      },
      %{
        name: :close_label,
        type: :string,
        default: "Dismiss",
        doc: "The accessible name of the close button."
      },
      %{
        name: :on_dismiss,
        type: :string,
        default: nil,
        doc: "The server event pushed with `%{id: id, reason: reason}` when the toast goes away.
          Required for hand-written toasts so the server can remove them."
      },
      %{
        name: :dismiss_params,
        type: :map,
        default: %{},
        doc: "Extra payload merged into the `on_dismiss` event."
      },
      %{
        name: :show_icon,
        type: :boolean,
        default: nil,
        doc:
          "Auto by default: hidden on the surface treatment, where the accent edge carries the intent,
          and shown as the compact intent icon on the other variants. Pass `true` to show it
          (the surface renders a large solid intent badge) or `false` to hide it everywhere.
          An explicit `:icon` slot always renders."
      },
      %{
        name: :progress,
        type: :any,
        default: nil,
        doc:
          "A number from `0` to `100`, `:indeterminate`, or `nil`. Renders a native `<progress>` bar for loading and async jobs."
      },
      %{
        name: :timer_bar,
        type: :boolean,
        default: true,
        doc:
          "Renders a faint countdown band along the bottom edge for timed toasts. It is on by default, shrinks
          over `duration`, and pauses with the stack. Ignored when `duration` is nil."
      },
      %{
        name: :swipe,
        type: :boolean,
        default: false,
        doc: "Allows a horizontal swipe to dismiss the toast on touch and pointer devices.
          Requires `dismissible`. The hook keeps vertical scrolling available."
      },
      %{
        name: :role,
        type: :string,
        default: nil,
        doc:
          "The live-region role. Defaults to `alert` for warning and danger, and `status` otherwise."
      },
      %{name: :flash_key, type: :string, default: nil, doc: false},
      %{name: :hide_on_dismiss, type: :boolean, default: false, doc: false},
      %{name: :rest, type: :global, doc: "Additional HTML attributes."}
    ],
    slots: [
      %{name: :inner_block, doc: "The toast body."},
      %{
        name: :icon,
        doc: "An icon rendered before the content. It replaces the intent's default icon."
      },
      %{name: :actions, doc: "Actions rendered below the body. May be repeated."},
      %{
        name: :inline_actions,
        doc: "Actions rendered on the title row. Use for a single primary acknowledgement,
          keep `dismissible` off when it replaces the close button."
      },
      %{
        name: :close,
        doc:
          "Content for the close button. The base falls back to a close icon when the slot is empty."
      }
    ]
  )

  @impl true
  def render(assigns) do
    ~H"""
    <% icon = render_slot(@icon) %>
    <% body = render_slot(@inner_block) %>
    <% actions = render_slot(@actions) %>
    <% inline_actions = render_slot(@inline_actions) %>
    <% close = render_slot(@close) %>
    <div {@rest} {@flint_parts[:root]}>
      <span :if={show_icon?(@show_icon, @rest) or present?(icon)} {@flint_parts[:icon]}>
        <%= if present?(icon) do %>
          {icon}
        <% else %>
          <FlintUI.Base.icon
            name={default_icon(@intent, icon_style(@rest))}
            class={icon_class(@intent)}
          />
        <% end %>
      </span>
      <div {@flint_parts[:content]}>
        <p :if={present?(@title)} {@flint_parts[:title]}>{@title}</p>
        <div :if={present?(inline_actions)} {@flint_parts[:inline_actions]}>
          {inline_actions}
        </div>
        <div :if={present?(body)} {@flint_parts[:body]}>{body}</div>
        <div :if={present?(actions)} {@flint_parts[:actions]}>{actions}</div>
      </div>
      <progress
        :if={not is_nil(@progress)}
        {@flint_parts[:progress]}
        max="100"
        value={progress_value(@progress)}
        aria-label={@title || "Progress"}
      />
      <div :if={timer_bar?(@timer_bar, @duration)} {@flint_parts[:timer]}>
        <span {@flint_parts[:timer_fill]}></span>
      </div>
      <FlintUI.Base.close_button
        :if={@dismissible}
        label={@close_label}
        {@flint_parts[:close]}
      >
        <%= if present?(close) do %>
          {close}
        <% else %>
          <FlintUI.Base.icon name="fl-icon-close" />
        <% end %>
      </FlintUI.Base.close_button>
    </div>
    """
  end

  ## Helpers

  defp role_for("danger"), do: "alert"
  defp role_for(_intent), do: "status"

  # The surface treatment shows the icon inside a solid intent badge, so it
  # uses a glyph that needs no circle of its own. The other variants keep the
  # circled intent icons.
  defp default_icon("neutral", :badge), do: "fl-icon-info"
  defp default_icon("info", :badge), do: "fl-icon-info"
  defp default_icon("success", :badge), do: "fl-icon-check"
  defp default_icon("warning", :badge), do: "fl-icon-warning"
  defp default_icon("danger", :badge), do: "fl-icon-close"
  defp default_icon("loading", :badge), do: "fl-icon-loading"

  defp default_icon("neutral", :compact), do: "fl-icon-info"
  defp default_icon("info", :compact), do: "fl-icon-info"
  defp default_icon("success", :compact), do: "fl-icon-success"
  defp default_icon("warning", :compact), do: "fl-icon-caution"
  defp default_icon("danger", :compact), do: "fl-icon-error"
  defp default_icon("loading", :compact), do: "fl-icon-loading"

  defp show_icon?(nil, rest), do: icon_style(rest) == :compact
  defp show_icon?(value, _rest), do: value

  defp icon_style(rest) do
    if rest_variant(rest) in [nil, "surface"], do: :badge, else: :compact
  end

  defp rest_variant(rest) when is_map(rest) do
    Map.get(rest, :"data-variant") || Map.get(rest, "data-variant")
  end

  defp rest_variant(_rest), do: nil

  defp icon_class("loading"), do: "fl-animate-spin"
  defp icon_class(_intent), do: nil

  defp progress_value(:indeterminate), do: nil
  defp progress_value(value), do: value

  defp timer_bar?(true, duration) when is_integer(duration) and duration > 0, do: true
  defp timer_bar?(_timer_bar, _duration), do: false

  defp dismiss_params(params) when params == %{}, do: nil
  defp dismiss_params(params) when is_map(params), do: JSON.encode!(params)
  defp dismiss_params(nil), do: nil

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, key, value), do: Map.put(map, key, value)

  defp maybe_flag(map, _key, false), do: map
  defp maybe_flag(map, key, true), do: Map.put(map, key, "")

  defp present?(nil), do: false
  defp present?(value) when is_binary(value), do: String.trim(value) != ""

  defp present?(rendered) do
    rendered |> Phoenix.HTML.Safe.to_iodata() |> IO.iodata_to_binary() |> String.trim() != ""
  end
end
